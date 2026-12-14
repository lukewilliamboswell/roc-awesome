import Topics

## Shared contract between the static publisher and the Signals app.
Catalog :: [].{
	Kind : [
		Platform,
		Package,
		Resource,
		Showcase,
	]
	Scope : [All, Only(Kind)]
	Topic : [AnyTopic, Tagged(Str)]
	Project : {
		title : Str,
		url : Str,
		kind : Kind,
		summary : Str,
		preview : Str,
		details : Str,
		tags : List(Str),
		keywords : List(Str),
		path : Str,
	}
	Manifest : {
		counts : Dict(Str, U64),
		topics : List(Str),
		topic_file : Str,
		projects : List(Project),
		keys : List(Str),
		cards : List(Str),
	}
	Query : {
		scope : Scope,
		term : Str,
		topic : Topic,
		page : U64,
	}
	Selection : { rows : List(U64), total : U64 }

	## The unfiltered search manifest has no corresponding browse button.
	kinds : List(Kind)
	kinds = [Platform, Package, Resource, Showcase]

	scopes : List(Scope)
	scopes = [All].concat(kinds.map(|kind| Only(kind)))

	category : Scope -> { slug : Str, label : Str }
	category = |scope| match scope {
		All => { slug: "all", label: "Projects" }
		Only(Platform) => { slug: "platform", label: "Platforms" }
		Only(Package) => { slug: "package", label: "Packages" }
		Only(Resource) => { slug: "resource", label: "Resources" }
		Only(Showcase) => { slug: "showcase", label: "Showcases" }
	}

	## The publisher URL is validated by the builder. Match a whole GitHub owner.
	is_official : Project -> Bool
	is_official = |project| match project.url.with_ascii_lowercased().split_on("/") {
		["https:", "", "github.com", "roc-lang", repo, ..] => !repo.is_empty() and !repo.starts_with("?") and !repo.starts_with("#")
		_ => False
	}

	parse_scope : Str -> Try(Scope, [UnknownScope(Str)])
	parse_scope = |slug| scopes.find_first(|scope| category(scope).slug == slug).map_err(|_| UnknownScope(slug))

	manifest_path : Scope -> Str
	manifest_path = |scope| "data/${category(scope).slug}.json"

	object_root = "data/objects"
	object_path : Str -> Str
	object_path = |digest| "${object_root}/${digest}.txt"

	page_size = 12.U64
	block_size = page_size * 8
	key_size = block_size * 4

	start : Query
	start = {
		scope: All,
		term: "",
		topic: AnyTopic,
		page: 1,
	}

	is_searching : Query -> Bool
	is_searching = |query| !query.term.trim().is_empty() or query.topic != AnyTopic

	## One project per line. Tabs delimit exact tags, spaces separate other fields.
	search_line : Project -> Str
	search_line = |project| {
		fields = Str.join_with(
			[
				project.title,
				project.url,
				project.summary,
				Str.join_with(project.keywords, " "),
				Str.join_with(project.tags.map(Topics.aliases).drop_if(Str.is_empty), " "),
			],
			" ",
		).replace_each("\n", " ").replace_each("\r", " ").replace_each("\t", " ")
		Str.join_with([fields].concat(project.tags).append(""), "\t").with_ascii_lowercased()
	}

	## Scan the matching text in manifest order, retaining just the requested page.
	select : Query, { total : U64, chunks : List(Str) } -> Selection
	select = |query, { total, chunks }| {
		offset = (query.page - 1) * page_size
		if !is_searching(query) {
			rows = List.from_iter((offset..<offset + page_size).iter()).keep_if(|index| index < total)
			return { rows, total }
		}
		words = query.term.trim().with_ascii_lowercased().split_on(" ").keep_if(|word| !word.is_empty())
		topic = match query.topic {
			AnyTopic => AnyTopic
			Tagged(tag) => Tagged("\t${tag.with_ascii_lowercased()}\t")
		}
		var $seen = 0.U64
		var $rows = []
		var $index = 0.U64
		for chunk in chunks {
			for line in chunk.split_on("\n") {
				has_topic = match topic {
					AnyTopic => True
					Tagged(tag) => line.contains(tag)
				}
				if has_topic and words.all(|word| line.contains(word)) {
					if $seen >= offset and $rows.len() < page_size {
						$rows = $rows.append($index)
					}
					$seen = $seen + 1
				}
				$index = $index + 1
			}
		}
		{ rows: $rows, total: $seen }
	}

	## The first page is already in the manifest. Other visible rows can share a block.
	blocks : Selection -> List(U64)
	blocks = |selection| selection.rows.fold(
		[],
		|acc, index| {
			block = index // block_size
			if (index < page_size or acc.contains(block)) acc else acc.append(block)
		},
	)
}

## Category names used in links round trip through the shared vocabulary.
expect Catalog.scopes.all(|scope| Catalog.parse_scope(Catalog.category(scope).slug) == Ok(scope))

## Unrecognized scopes cannot name a file.
expect Catalog.parse_scope("other") == Err(UnknownScope("other"))

## Projects sharing a name remain independently searchable by URL and topic.
expect {
	first : Catalog.Project
	first = {
		kind: Package,
		title: "Calendar",
		tags: ["date-time"],
		keywords: ["recurrence"],
		url: "https://one.example/calendar",
		summary: "Gregorian dates",
		preview: "",
		details: "",
		path: "p/1.html",
	}
	second = {
		..first,
		url: "https://two.example/calendar",
		path: "p/2.html",
	}
	index = { total: 2, chunks: [Catalog.search_line(first), Catalog.search_line(second)] }
	by_author = {
		..Catalog.start,
		term: "DATES  two.example",
		topic: Tagged("date-time"),
	}
	actual = {
		name: Catalog.select({ ..Catalog.start, term: "calendar" }, index).rows,
		author: Catalog.select(by_author, index).rows,
		alias: Catalog.select({ ..Catalog.start, term: "datetime" }, index).rows,
		keyword: Catalog.select({ ..Catalog.start, term: "recurrence" }, index).rows,
		keyword_as_topic: Catalog.select({ ..Catalog.start, topic: Tagged("recurrence") }, index).rows,
		partial_tag: Catalog.select({ ..Catalog.start, topic: Tagged("time") }, index).rows,
	}
	actual == {
		name: [0, 1],
		author: [1],
		alias: [0, 1],
		keyword: [0, 1],
		keyword_as_topic: [],
		partial_tag: [],
	}
}

## The first page requires no additional requests.
expect Catalog.blocks({ rows: [0, 11], total: 2 }) == []

## Visible rows request each distinct block once, in order.
expect Catalog.blocks({
	rows: [
		0,
		12,
		15,
		98,
		201,
	],
	total: 5,
}) == [
	0,
	1,
	2,
]

## Browsing the last page uses the total count without reading search files.
expect Catalog.select({ ..Catalog.start, page: 3 }, { total: 25, chunks: [] }) == { rows: [24], total: 25 }

## Search pagination counts matches across file boundaries.
expect {
	query = {
		..Catalog.start,
		term: "roc",
		page: 2,
	}
	chunks = [Str.join_with(List.repeat("roc", 12), "\n"), "skip\nroc"]
	Catalog.select(query, { total: 14, chunks }) == { rows: [13], total: 13 }
}

## The writer and browser use the same names for manifests and immutable objects.
expect {
	manifest = Catalog.manifest_path(Only(Package))
	object = Catalog.object_path("abc")
	{ manifest, object } == { manifest: "data/package.json", object: "data/objects/abc.txt" }
}
