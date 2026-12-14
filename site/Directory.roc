import pf.Engine exposing [Elem, Row, RowRef, Signal, State]
import pf.Html
import pf.Url
import Catalog

Directory :: [].{
	program : Engine.Program
	program = Engine.program_boot(
		{ max_inflight: 128 },
		|boot| Engine.state(initial(boot.url), view),
	)
}

Presentation : [Grid, Compact]

Location : { query : Catalog.Query, presentation : Presentation }

Model : { query : Catalog.Query, retry : U64, presentation : Presentation, filters_open : Bool, topics_open : Bool, expanded : Set(Str) }

Status : [
	Loading,
	Ready,
	Failed(Problem),
]

Problem : [
	Download(Engine.HttpError),
	InvalidManifest,
	InvalidBlock,
	MissingProject,
]

DirectoryPage : { projects : List(Catalog.Project), total : U64 }

Index : { status : Status, manifest : Catalog.Manifest }

Matches : { status : Status, selection : Catalog.Selection }

Files : Engine.Gathered(Str, Engine.HttpError)

Responses : { status : Status, bodies : List(Str) }

Request : { path : Str, retry : U64 }

Screen : { status : Status, page : DirectoryPage }

# Ignore unsupported query parameters when opening a shared URL.
initial : Str -> Model
initial = |uri| {
	var $query = Catalog.start
	var $presentation = Grid
	pairs = Url.parse(uri).map_ok(|url| url.query_pairs()) ?? []
	for (name, value) in pairs {
		match name {
			"view" if value == "list" => {
				$presentation = Compact
			}
			"kind" => {
				scope = Catalog.parse_scope(value) ?? All
				$query = { ..$query, scope }
			}
			"q" => {
				$query = { ..$query, term: value }
			}
			"tag" if !value.is_empty() => {
				$query = { ..$query, topic: Tagged(value) }
			}
			"page" => {
				match U32.from_str(value) {
					Ok(page) if page > 0 => {
						$query = { ..$query, page: page.to_u64() }
					}
					_ => {}
				}
			}
			_ => {}
		}
	}
	{ query: $query, retry: 0, presentation: $presentation, filters_open: False, topics_open: False, expanded: Set.empty() }
}

location : Location -> Str
location = |{ query, presentation }| {
	base : Url
	base = "/"
	var $url = base
	if query.scope != All {
		$url = $url.append_query_param("kind", Catalog.category(query.scope).slug)
	}
	if !query.term.is_empty() {
		$url = $url.append_query_param("q", query.term)
	}
	match query.topic {
		Tagged(tag) => {
			$url = $url.append_query_param("tag", tag)
		}
		AnyTopic => {}
	}
	if query.page != 1 {
		$url = $url.append_query_param("page", query.page.to_str())
	}
	if presentation == Compact {
		$url = $url.append_query_param("view", "list")
	}
	$url.to_str().drop_prefix("/")
}

navigate : Location -> List(Engine.Ask({}, [Refused]))
navigate = |current| {
	suffix = location(current)
	[Engine.command(Engine.replace(if (suffix.is_empty()) "./" else suffix))]
}

empty : Index
empty = {
	status: Loading,
	manifest: {
		projects: [],
		topics: [],
		topic_file: "",
		counts: Dict.empty(),
		keys: [],
		cards: [],
	},
}

loaded : Index, Request, Try(Str, Engine.HttpError) -> Index
loaded = |old, _request, response| match response {
	Ok(body) => match Json.parse(body) {
		Ok(manifest) => { status: Ready, manifest }
		Err(_) => { ..old, status: Failed(InvalidManifest) }
	}
	Err(problem) => { ..old, status: Failed(Download(problem)) }
}

view : State(ctx, Model) -> Elem(ctx)
view = |model| {
	query = model.signal().map(|state| state.query)
	Html.div(
		"directory",
		[
			Engine.watch(
				Engine.const({}),
				|_unit| [Engine.popstate({})],
				model.on_result(
					|state, _unit, result| match result {
						Ok(uri) => initial(uri)
						Err(Refused) => state
					},
				),
			),
			Engine.watch_changes(
				model.signal().map(|state| { query: state.query, presentation: state.presentation }),
				navigate,
				Engine.ignore({}),
			),
			Html.div(
				"search",
				[
					Html.text_input(
						Engine.const("Search projects"),
						"search",
						query.map(|current| current.term),
						[
							Engine.attr("placeholder", "Search by name, URL or keyword"),
							Engine.attr("id", "search"),
							Engine.attr("autocomplete", "off"),
						],
						model.set_value(
							|state, term| {
								..state,
								topics_open: False,
								query: {
									..state.query,
									term,
									page: 1,
								},
							},
						),
					),
					Engine.when(
						query.map(|current| current.term.is_empty()),
						|| Engine.element(
							"kbd",
							[],
							[Engine.text("/")],
						),
						|| Html.button(
							"×",
							[Html.aria_label("Clear search")],
							model.update(
								|state| {
									..state,
									query: {
										..state.query,
										term: "",
										page: 1,
									},
								},
							),
						),
					),
				],
			),
			Engine.resource(
				model.signal().map(
					|state| {
						path: Catalog.manifest_path(state.query.scope),
						retry: state.retry,
					},
				),
				{
					init: empty,
					pending: |old, _request| { ..old, status: Loading },
					plan: |request| [Engine.http_body({ url: request.path, cache: NoCache })],
					resolve: loaded,
				},
				|index| search(model.lift(), index),
			),
		],
	)
}

fetch : Request -> Engine.Ask(Str, Engine.HttpError)
fetch = |request| Engine.http_body({
	url: Catalog.object_path(request.path),
	cache: ForceCache,
})

# Preserve input order even if later files arrive first.
responses : Files -> Responses
responses = |files| {
	var $bodies = []
	var $status = Ready
	for job in files.jobs {
		match job {
			Answered(body) => {
				$bodies = $bodies.append(body)
			}
			Failed(problem) => {
				return { status: Failed(Download(problem)), bodies: [] }
			}
			Working => {
				$status = Loading
			}
		}
	}
	{ status: $status, bodies: $bodies }
}

search : State(ctx, Model), Signal(ctx, Index) -> Elem(ctx)
search = |model, index| {
	# A changed term or page within one scope reuses the same search files.
	inputs = { index, state: model.signal() }.Signal
	requests = inputs.map(
		|{ index: current, state }|
			if current.status == Ready and Catalog.is_searching(state.query) {
				current.manifest.keys.map(|path| { path, retry: state.retry })
			} else [],
	)
	Engine.gather(
		fetch,
		requests,
		|files| {
			questions = { files, inputs: inputs.lift() }.Signal
			found = questions.map(
				|{ files: jobs, inputs: { index: current, state } }| {
					keys = responses(jobs)
					manifest = current.manifest
					status = if (current.status == Ready) keys.status else current.status
					if status != Ready {
						return { status, selection: { rows: [], total: 0 } }
					}
					chunks = if (manifest.keys.is_empty()) manifest.projects.map(Catalog.search_line) else keys.bodies
					match manifest.counts.get(Catalog.category(state.query.scope).slug) {
						Ok(total) => {
							selection = Catalog.select(state.query, { total, chunks })
							{ status, selection }
						}
						Err(_) => { status: Failed(InvalidManifest), selection: { rows: [], total: 0 } }
					}
				},
			)
			outer = model.lift()
			catalog = index.lift()
			Engine.derive(
				found,
				|matches| results(outer.lift(), { index: catalog.lift(), matches }),
			)
		},
	)
}

results : State(ctx, Model), { index : Signal(ctx, Index), matches : Signal(ctx, Matches) } -> Elem(ctx)
results = |model, { index, matches }| {
	plan = {
		matches,
		index,
		retry: model.signal().map(|state| state.retry),
	}.Signal
	requests = plan.map(
		|{ matches: found, index: catalog, retry }| {
			if found.status != Ready {
				return []
			}
			var $requests = []
			for block in Catalog.blocks(found.selection) {
				match catalog.manifest.cards.get(block) {
					Ok(path) => {
						$requests = $requests.append({ path, retry })
					}
					Err(_) => {
						return []
					}
				}
			}
			$requests
		},
	)
	Engine.gather(
		fetch,
		requests,
		|files| {
			inputs = { files, plan: plan.lift() }.Signal
			answer = inputs.map(
				|{ files: jobs, plan: request }| assemble({
					manifest: request.index.manifest,
					matches: request.matches,
					files: responses(jobs),
				}),
			)
			state = model.lift()
			sidebar = index.lift()
			# Keep the last page mounted while a manifest or block is in flight.
			# The gathers above own all I/O.
			Engine.resource(
				answer,
				{
					init: { status: Loading, page: { projects: [], total: 0 } },
					pending: retain_page,
					plan: |_current| [],
					resolve: |current, _request, _result| current,
				},
				|screen| directory(state.lift(), { index: sidebar.lift(), screen }),
			)
		},
	)
}

retain_page : Screen, Screen -> Screen
retain_page = |previous, current| if current.status == Loading {
	{ ..current, page: previous.page }
} else current

assemble : { manifest : Catalog.Manifest, matches : Matches, files : Responses } -> Screen
assemble = |{ manifest, matches, files }| {
	status = if (matches.status == Ready) files.status else matches.status
	selection = matches.selection
	pending = { status, page: { projects: [], total: selection.total } }
	if status != Ready {
		return pending
	}
	blocks = Catalog.blocks(selection)
	if blocks.len() != files.bodies.len() {
		return { ..pending, status: Failed(InvalidManifest) }
	}
	var $by_row = Dict.empty()
	for (index, body) in files.bodies.iter().with_index() {
		block = blocks.get(index) ?? crash "assemble: one requested block per response"
		rows : Try(List(Catalog.Project), [InvalidJson(Str)])
		rows = Json.parse(body)
		match rows {
			Err(_) => {
				return { ..pending, status: Failed(InvalidBlock) }
			}
			Ok(projects) => {
				for (position, project) in projects.iter().with_index() {
					$by_row = $by_row.insert(block * Catalog.block_size + position, project)
				}
			}
		}
	}
	var $visible = []
	for row in selection.rows {
		if row < Catalog.page_size {
			match manifest.projects.get(row) {
				Ok(project) => {
					$visible = $visible.append(project)
				}
				Err(_) => {
					return { ..pending, status: Failed(MissingProject) }
				}
			}
		} else {
			match $by_row.get(row) {
				Ok(project) => {
					$visible = $visible.append(project)
				}
				Err(_) => {
					return { ..pending, status: Failed(MissingProject) }
				}
			}
		}
	}
	{ status: Ready, page: { projects: $visible, total: selection.total } }
}

view_button : State(ctx, Model), Presentation -> Elem(ctx)
view_button = |model, presentation| {
	label = match presentation {
		Grid => "Cards"
		Compact => "List"
	}
	Engine.element(
		"button",
		[
			Html.flag("aria-pressed", model.signal().map(|state| state.presentation == presentation)),
			Engine.on_click(model.update(|state| { ..state, presentation, topics_open: False })),
		],
		[Engine.text(label)],
	)
}

topic_buttons : State(ctx, Model), Signal(ctx, List(Str)) -> Elem(ctx)
topic_buttons = |model, items| Html.div(
	"topics",
	[
		Engine.each(
			items.map(Engine.Rows.by_position),
			|row| {
				active = model.lift_row()
				topic = row.item()
				pressed = active.signal().map2(topic, |state, tag| state.query.topic == Tagged(tag))
				Html.button_s(
					topic,
					[Html.flag("aria-pressed", pressed)],
					active.update_by(
						topic,
						|state, tag| {
							choice = if (state.query.topic == Tagged(tag)) AnyTopic else Tagged(tag)
							{
								..state,
								topics_open: False,
								filters_open: False,
								query: {
									..state.query,
									page: 1,
									topic: choice,
								},
							}
						},
					),
				)
			},
		),
	],
)

TopicResult : [Loading, Found(List(Str)), Failed]

resolve_topics : TopicResult, Str, Try(Str, Engine.HttpError) -> TopicResult
resolve_topics = |_old, _digest, response| match response {
	Err(_) => Failed
	Ok(body) => match Json.parse(body) {
		Ok(items) => Found(items)
		Err(_) => Failed
	}
}

matching_topics : TopicResult, Str -> List(Str)
matching_topics = |response, filter| match response {
	Found(all) => {
		needle = filter.trim().with_ascii_lowercased()
		all.keep_if(|tag| tag.with_ascii_lowercased().contains(needle))
	}
	_ => []
}

topic_finder : State(ctx, Model), Signal(ctx, TopicResult) -> Elem(ctx)
topic_finder = |model, answer| Engine.state(
	"",
	|term| {
		items = answer.lift().map2(term.signal(), matching_topics)
		message = answer.lift().map2(
			items,
			|response, matching| match response {
				Loading => "Loading topics…"
				Failed => "Couldn’t load topics. Close and reopen to retry."
				Found(_) if matching.is_empty() => "No matching topics."
				Found(_) if matching.len() == 1 => "1 topic"
				Found(_) => "${matching.len().to_str()} topics"
			},
		)
		Html.div(
			"topic-finder",
			[
				Html.text_input(
					Engine.const("Find a topic"),
					"search",
					term.signal(),
					[Engine.attr("placeholder", "Find a topic"), Engine.attr("autocomplete", "off")],
					term.set_value(|_old, value| value),
				),
				Html.p_s(message, [Engine.attr("aria-live", "polite")]),
				topic_buttons(model.lift(), items),
			],
		)
	},
)

topic_toggle : State(ctx, Model) -> Elem(ctx)
topic_toggle = |model| {
	visible = model.signal().map(|state| state.topics_open)
	Html.button_s(
		visible.map(|show| if (show) "Close topics" else "All topics"),
		[Engine.class("expand-topics"), Html.flag("aria-expanded", visible)],
		model.update(|state| { ..state, topics_open: !state.topics_open, filters_open: False }),
	)
}

topic_browser : State(ctx, Model), Signal(ctx, Index) -> Elem(ctx)
topic_browser = |model, index| {
	file = index.map(|current| current.manifest.topic_file)
	Engine.when(
		model.signal().map(|state| state.topics_open),
		|| Engine.when(
			file.map(|path| path.is_empty()),
			|| topic_finder(model, index.map(|current| Found(current.manifest.topics))),
			|| Engine.resource(
				file,
				{
					init: Loading,
					pending: |_old, _path| Loading,
					plan: |path| [fetch({ path, retry: 0 })],
					resolve: resolve_topics,
				},
				|answer| topic_finder(model.lift(), answer),
			),
		),
		|| Engine.text(""),
	)
}

directory : State(ctx, Model), { index : Signal(ctx, Index), screen : Signal(ctx, Screen) } -> Elem(ctx)
directory = |model, { index, screen }| {
	query = model.signal().map(|state| state.query)
	page = screen.map(|current| current.page)
	phase = screen.map(
		|current| match current.status {
			Ready => ShowPage
			Loading if current.page.projects.is_empty() => ShowProgress
			Loading => ShowPage
			Failed(_) => ShowRetry
		},
	)
	Html.div(
		"layout",
		[
			Engine.element(
				"aside",
				[],
				[
					Engine.element(
						"button",
						[
							Engine.class("show-filters"),
							Html.flag("aria-expanded", model.signal().map(|state| state.filters_open)),
							Engine.on_click(model.update(|state| { ..state, filters_open: !state.filters_open, topics_open: False })),
						],
						[Engine.text("Filter by type or topic")],
					),
					Engine.element(
						"h2",
						[],
						[Engine.text("Browse")],
					),
					Html.div(
						"types",
						Catalog.scopes.map(
							|scope| {
								category = Catalog.category(scope)
								count = index.map(|current|
									current.manifest.counts.get(category.slug).map_ok(U64.to_str) ?? "")
								Engine.element(
									"button",
									[
										Engine.class("filter ${category.slug}"),
										Html.flag("aria-pressed", query.map(|now| now.scope == scope)),
										Engine.on_click(
											model.update(
												|state| {
													..state,
													topics_open: False,
													query: {
														..state.query,
														scope,
														page: 1,
													},
												},
											),
										),
									],
									[Engine.text(category.label), Html.span_s(count, [])],
								)
							},
						),
					),
					Engine.element(
						"h2",
						[],
						[Engine.text("Common topics")],
					),
					topic_buttons(model, index.map(|current| current.manifest.topics)),
				],
			),
			Engine.element(
				"section",
				[Engine.class("results"), Html.flag("aria-busy", screen.map(|current| current.status == Loading))],
				[
					Html.div(
						"toolbar",
						[
							Engine.element(
								"h2",
								[Engine.attr("aria-live", "polite")],
								[
									Html.span_s(page.map(|current| current.total.to_str()), []),
									Engine.text_s(
										query.map2(
											page,
											|now, current| {
												label = Catalog.category(now.scope)
												if current.total == 1 {
													if (now.scope == All) " project" else " ${label.slug}"
												} else {
													if (now.scope == All) " projects" else " ${label.label.with_ascii_lowercased()}"
												}
											},
										),
									),
								],
							),
							Engine.when(
								query.map(|now| Catalog.is_searching(now) or now.scope != All),
								|| Html.button(
									"Clear filters",
									[Engine.class("clear")],
									model.update(|state| { ..state, topics_open: False, query: Catalog.start }),
								),
								|| Engine.text(""),
							),
							topic_toggle(model),
							Html.div(
								"presentation",
								[view_button(model, Grid), view_button(model, Compact)],
							),
						],
					),
					Engine.when(
						query.map(|now| now.topic != AnyTopic),
						|| Html.button_s(
							query.map(
								|now| match now.topic {
									Tagged(tag) => "${tag}  ×"
									AnyTopic => ""
								},
							),
							[Engine.class("active-tag"), Html.aria_label("Remove tag filter")],
							model.update(
								|state| {
									..state,
									query: {
										..state.query,
										topic: AnyTopic,
										page: 1,
									},
								},
							),
						),
						|| Engine.text(""),
					),
					topic_browser(model, index),
					Engine.switch(
						phase,
						[
							ShowPage,
							ShowProgress,
							ShowRetry,
						],
						|stage| match stage {
							ShowPage => listings(model, screen)
							ShowProgress => Html.div("notice", [Engine.text("Loading projects…")])
							ShowRetry => Html.div(
								"notice",
								[
									Engine.text("Couldn’t load these projects."),
									Html.button(
										"Retry",
										[],
										model.update(|state| { ..state, retry: state.retry + 1 }),
									),
									Html.link(
										"Directory",
										"./",
										[],
									),
								],
							)
						},
					),
				],
			),
		],
	)
}

listings : State(ctx, Model), Signal(ctx, Screen) -> Elem(ctx)
listings = |model, screen| {
	filtered = screen.map(|current| current.page)
	query = model.signal().map(|state| state.query)
	pages = filtered.map(|page| (page.total + Catalog.page_size - 1) // Catalog.page_size)
	Engine.element(
		"div",
		[Engine.class("listings"), Engine.attr_presence("inert", screen.map(|current| if (current.status == Loading) Present("") else Absent))],
		[
			Engine.when(
				filtered.map(|page| page.projects.is_empty()),
				|| Html.div(
					"notice",
					[
						Engine.text("No projects match these filters."),
						Html.button(
							"Show all projects",
							[],
							model.update(|state| { ..state, topics_open: False, query: Catalog.start }),
						),
					],
				),
				|| Engine.element(
					"div",
					[
						Engine.class_s(
							model.signal().map(
								|state| match state.presentation {
									Grid => "grid"
									Compact => "compact"
								},
							),
						),
					],
					[
						Engine.each(
							filtered.map(|page| Engine.Rows.by_position(page.projects)),
							|row| card(model.lift_row(), row),
						),
					],
				),
			),
			Engine.when(
				pages.map(|count| count > 1),
				|| Html.div(
					"pages",
					[
						Html.button(
							"← Previous",
							[Html.disabled(query.map(|now| now.page == 1))],
							model.update(|state| { ..state, query: { ..state.query, page: state.query.page - 1 } }),
						),
						Engine.text_s(query.map2(pages, |now, count| "Page ${now.page.to_str()} of ${count.to_str()}")),
						Html.button(
							"Next →",
							[Html.disabled(query.map2(pages, |now, count| now.page >= count))],
							model.update(|state| { ..state, query: { ..state.query, page: state.query.page + 1 } }),
						),
					],
				),
				|| Engine.text(""),
			),
		],
	)
}

Detail : [Loading, Failed, Ready(Str)]

## Only the matching pre-rendered fragment from Page.details can enter the HTML wrapper.
resolve_details : Detail, Str, Try(Str, Engine.HttpError) -> Detail
resolve_details = |_old, digest, response| match response {
	Ok(html) if Crypto.SHA256.hash(html.to_utf8()).to_hex() == digest => Ready(html)
	_ => Failed
}

expanded_details : Signal(ctx, Str) -> Elem(ctx)
expanded_details = |digest| Engine.resource(
	digest,
	{
		init: Loading,
		pending: |_previous, _digest| Loading,
		plan: |hash| [fetch({ path: hash, retry: 0 })],
		resolve: resolve_details,
	},
	|answer| Html.unsafe_html(
		"div",
		[Engine.class("expanded-body"), Engine.attr("aria-live", "polite")],
		answer.map(
			|result| match result {
				Ready(html) => html
				Loading => "<p>Loading details…</p>"
				Failed => "<p>Couldn’t load details. Reopen to retry or use the project page.</p>"
			},
		),
	),
)

toggle_project : Model, Str -> Model
toggle_project = |state, path| {
	expanded = if (state.expanded.contains(path)) state.expanded.remove(path) else state.expanded.insert(path)
	{ ..state, expanded }
}

card : State(Row(ctx, Catalog.Project), Model), RowRef(ctx, Catalog.Project) -> Elem(Row(ctx, Catalog.Project))
card = |model, row| {
	kind = row.field(|project| Catalog.category(Only(project.kind)).slug)
	path = row.field(|project| project.path)
	title = row.field(|project| project.title)
	digest = row.field(|project| project.details)
	has_details = digest.map(|hash| !hash.is_empty())
	open = model.signal().map2(path, |state, key| state.expanded.contains(key))
	toggle = model.update_by(path, toggle_project)
	Engine.element(
		"article",
		[Engine.class_s(kind.map(|slug| "card ${slug}"))],
		[
			Html.div(
				"identity",
				[
					Html.div(
						"card-head",
						[
							Engine.element(
								"h3",
								[],
								[
									Engine.when(
										has_details,
										|| Html.button_s(title, [Html.flag("aria-expanded", open)], toggle),
										|| Engine.element("a", [Engine.attr_s("href", path)], [Engine.text_s(title)]),
									),
								],
							),
							Html.span_s(kind, [Engine.class("kind")]),
						],
					),
					Engine.element(
						"a",
						[Engine.class("url"), Engine.attr_s("href", row.field(|project| project.url))],
						[Engine.text_s(row.field(|project| project.url.drop_prefix("https://")))],
					),
				],
			),
			Html.p_s(row.field(|project| project.summary), [Engine.class("summary")]),
			Engine.when(
				has_details,
				|| Html.div(
					"disclosure",
					[
						Engine.element(
							"button",
							[
								Engine.class("read-more"),
								Html.flag("aria-expanded", open),
								Html.aria_label_s(title.map2(open, |name, shown| if (shown) "Collapse ${name}" else "Read more about ${name}")),
								Engine.on_click(toggle),
							],
							[
								Engine.when(open, || Engine.text(""), || Html.span_s(row.field(|project| project.preview), [Engine.class("excerpt")])),
								Html.span_s(open.map(|shown| if (shown) "Show less" else "Read more"), [Engine.class("read-label")]),
							],
						),
						Engine.when(open, || Engine.element("a", [Engine.class("permalink"), Engine.attr_s("href", path)], [Engine.text("Project page")]), || Engine.text("")),
					],
				),
				|| Engine.text(""),
			),
			Engine.when(open, || expanded_details(digest), || Engine.text("")),
			Html.div(
				"tags",
				[
					Engine.each(
						row.field(|project| Engine.Rows.by_position(project.tags)),
						|tag| Html.button_s(
							tag.item(),
							[],
							model.lift_row().update_by(
								tag.item(),
								|state, value| {
									..state,
									topics_open: False,
									query: {
										..state.query,
										topic: Tagged(value),
										page: 1,
									},
								},
							),
						),
					),
				],
			),
		],
	)
}

## An open project follows its URL-derived path when search results change order.
expect {
	both = toggle_project(toggle_project(initial("/"), "p/1.html"), "p/2.html")
	toggle_project(both, "p/1.html").expanded == Set.from_list(["p/2.html"])
}

## A missing or mismatched detail file cannot replace the card's HTML.
expect {
	body = "<p>Details</p>"
	hash = Crypto.SHA256.hash(body.to_utf8()).to_hex()
	resolve_details(Loading, hash, Ok(body)) == Ready(body) and resolve_details(Loading, hash, Ok("Other")) == Failed
}

## The topic picker searches the available vocabulary, preserving exact tag names.
expect matching_topics(Found(["cli", "http", "https"]), " HTTP ") == ["http", "https"]

## A malformed topic file does not look like an empty result.
expect resolve_topics(Loading, "", Ok("broken")) == Failed

## Unrecognized parameters and page zero open the first page.
expect initial("/?kind=invalid&page=0").query == Catalog.start

## Shareable searches restore all filters even under a site prefix.
expect {
	query : Catalog.Query
	query = {
		term: "x & y",
		scope: Only(Tool),
		topic: Tagged("cli"),
		page: 2,
	}
	restored = initial("/roc-awesome/${location({ query, presentation: Grid })}")
	restored.query == query and restored.presentation == Grid
}

## Cards are the default and compact lists can still be shared.
expect initial("/?view=list").presentation == Compact and location({ query: Catalog.start, presentation: Grid }) == ""

## Loading preserves the previous page, but errors and empty results replace it.
expect {
	old = { status: Ready, page: { projects: [], total: 20 } }
	loading = { status: Loading, page: { projects: [], total: 0 } }
	failed = { ..loading, status: Failed(InvalidBlock) }
	retain_page(old, loading).page == old.page and retain_page(old, failed) == failed and retain_page(old, { ..loading, status: Ready }).page.total == 0
}

## A malformed response is distinct from a failed download.
expect loaded(
	empty,
	{ path: "data/all.json", retry: 0 },
	Ok("broken"),
).status == Failed(InvalidManifest)

## Visible projects can come from both the manifest and multiple card blocks.
expect {
	project : Catalog.Project
	project = {
		title: "Card",
		kind: Package,
		tags: ["demo"],
		url: "https://example.org/card",
		summary: "Example",
		preview: "",
		details: "",
		path: "p/1.html",
	}
	first = Json.to_str(List.repeat({ ..project, title: "First block" }, 13))
	second = Json.to_str([project, { ..project, title: "Second block" }])
	result = assemble({
		manifest: { ..empty.manifest, projects: [project] },
		matches: {
			status: Ready,
			selection: {
				rows: [
					0,
					12,
					97,
				],
				total: 3,
			},
		},
		files: { status: Ready, bodies: [first, second] },
	})
	result.page.projects.map(|card_project| card_project.title) == [
		"Card",
		"First block",
		"Second block",
	]
}

## An unreadable card block offers retry rather than a partial page.
expect assemble({
	manifest: empty.manifest,
	matches: { status: Ready, selection: { rows: [12], total: 1 } },
	files: { status: Ready, bodies: ["broken"] },
}).status == Failed(InvalidBlock)
