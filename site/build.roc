app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	parser: "https://github.com/lukewilliamboswell/roc-parser/releases/download/8.0.0/QPjv6NUUjYwRwr35Xfj1pjfTLRMre7ZnWq2zyQpxs7M.tar.zst",
}

import cli.OsStr
import cli.Path
import cli.Stdout
import cli.Url
import parser.Yaml
import Catalog
import Llm
import Page

Submission : {
	url : Url,
	kind : Str,
	tags : List(Str),
	keywords : Try(List(Str), [Missing]),
	summary : Str,
	title : Try(Str, [Missing]),
	docs : Try(Url, [Missing]),
	examples : Try(Url, [Missing]),
	source : Try(Url, [Missing]),
	description : Try(Str, [Missing]),
}

Publication : { project : Catalog.Project, page : Page, markdown : Llm, fragment : Page }

# Parse each link at the YAML boundary and validate the whole input before writing.
prepare : Str -> Try(List(Publication), _)
prepare = |source| {
	decoded : Try(List(Submission), [InvalidYaml(Yaml.Error)])
	decoded = Yaml.decode_str(source, { unknown_keys: Reject })
	submissions = decoded?
	var $paths = Set.empty()
	var $publications = []
	for submission in submissions {
		url = submission.url.to_str()
		for destination in [
			Ok(submission.url),
			submission.docs,
			submission.examples,
			submission.source,
		] {
			match destination {
				Ok(link) if link.scheme() != Https => {
					return Err(RequiresHttps(link.to_str()))
				}
				_ => {}
			}
		}
		scope = Catalog.parse_scope(submission.kind)?
		kind = match scope {
			Only(category) => category
			All => {
				return Err(ExpectedProjectKind(url))
			}
		}
		title = submission.title ?? url.drop_prefix("https://")
		if title.trim().is_empty() {
			return Err(EmptyTitle(url))
		}
		if submission.summary.trim().is_empty() {
			return Err(EmptySummary(url))
		}
		if submission.tags.is_empty() {
			return Err(MissingTags(url))
		}
		if Set.from_list(submission.tags).len() != submission.tags.len() {
			return Err(DuplicateTag(url))
		}
		for tag in submission.tags {
			if tag.is_empty() or tag != tag.with_ascii_lowercased() or tag.contains(" ") or tag.contains("\n") or tag.contains("\r") or tag.contains("\t") {
				return Err(InvalidTag({ url, tag }))
			}
		}
		# Short numeric permalink derived from the entire URL, with collision detection.
		code = url.to_utf8().fold(0.U64, |hash, byte| (hash * 257 + byte.to_u64()) % 10000000000000061)
		path = "p/${code.to_str()}.html"
		if $paths.contains(path) {
			return Err(DuplicatePath({ url, path }))
		}
		$paths = $paths.insert(path)
		details = {
			links: {
				project: submission.url,
				docs: submission.docs,
				examples: submission.examples,
				source: submission.source,
			},
			description: submission.description ?? "",
		}
		fragment = Page.details(details)
		body = fragment.to_str()
		project : Catalog.Project
		project = {
			url,
			title,
			kind,
			path,
			summary: submission.summary,
			tags: submission.tags,
			keywords: submission.keywords ?? [],
			preview: Page.preview(details.description),
			details: if (body.is_empty()) "" else digest(body),
		}
		page = Page.project(project, fragment)
		markdown = Llm.project(project, details)
		$publications = $publications.append({ project, page, markdown, fragment })
	}
	Ok($publications)
}

# Lexicographic ordering by case-folded UTF-8, independent of the machine locale.
alphabetical : Str, Str -> [Before, Same, After]
alphabetical = |left, right| {
	first = left.with_ascii_lowercased().to_utf8()
	second = right.with_ascii_lowercased().to_utf8()
	for (index, byte) in first.iter().with_index() {
		match second.get(index) {
			Err(_) => {
				return After
			}
			Ok(other) if byte != other => {
				return byte.order_relative_to(other)
			}
			Ok(_) => {}
		}
	}
	first.len().order_relative_to(second.len())
}

## Cards and their search lines share this order, even across page boundaries.
ordered_projects : List(Catalog.Project) -> List(Catalog.Project)
ordered_projects = |projects| {
	by_title = projects.sort_with(|left, right| alphabetical(left.title, right.title))
	by_kind = Catalog.kinds.fold([], |rows, kind| rows.concat(by_title.keep_if(|row| row.kind == kind)))
	by_kind.keep_if(Catalog.is_official).concat(by_kind.drop_if(Catalog.is_official))
}

ranked_topics : List(Catalog.Project) -> List(Str)
ranked_topics = |projects| {
	var $counts = Dict.empty()
	for project in projects {
		for tag in project.tags {
			$counts = $counts.insert(tag, ($counts.get(tag) ?? 0.U64) + 1)
		}
	}
	counts = $counts
	counts.keys()
		.sort_with(alphabetical)
		.sort_by_reversed(|tag| counts.get(tag) ?? crash "ranked_topics: keys came from counts")
}

write! = |{ name, content }| Path.write_utf8!(Path.utf8("public/${name}"), content)

digest : Str -> Str
digest = |content| Crypto.SHA256.hash(content.to_utf8()).to_hex()

publish! = |content| {
	hash = digest(content)
	write!({ name: Catalog.object_path(hash), content })?
	Ok(hash)
}

# Select all matching content using the same ordering for keys and cards.
publish_scope! = |group, { counts, scope }| {
	var $keys = []
	var $cards = []
	var $start = 0.U64
	if group.len() > Catalog.page_size {
		while $start < group.len() {
			rows = group.sublist({ start: $start, len: Catalog.block_size })
			$cards = $cards.append(publish!(Json.to_str(rows))?)
			if $start % Catalog.key_size == 0 {
				slice = group.sublist({ start: $start, len: Catalog.key_size })
				$keys = $keys.append(publish!(Str.join_with(slice.map(Catalog.search_line), "\n"))?)
			}
			$start = $start + Catalog.block_size
		}
	}
	ranked = ranked_topics(group)
	topics = ranked.take_first(10)
	topic_file = if ranked.len() > topics.len() {
		publish!(Json.to_str(ranked.sort_with(alphabetical)))?
	} else ""
	manifest : Catalog.Manifest
	manifest = {
		counts,
		topics,
		topic_file,
		projects: group.take_first(Catalog.page_size),
		keys: $keys,
		cards: $cards,
	}
	write!({
		name: Catalog.manifest_path(scope),
		content: Json.to_str(manifest),
	})
}

cache_headers = || {
	manifests = Catalog.scopes.map(|scope| "/${Catalog.manifest_path(scope)}\n  Cache-Control: no-cache")
	fresh = [
		"/",
		"/index.html",
		"/p/*",
		"/license.txt",
		"/style.css",
		"/favicon.svg",
		"/contours.svg",
		"/ui.js",
	].map(|path| "${path}\n  Cache-Control: no-cache")
	immutable = ["/${Catalog.object_root}/*", "/assets/*"].map(|path|
		"${path}\n  Cache-Control: public, max-age=31536000, immutable")
	text_index = "/llms.txt\n  Content-Type: text/plain; charset=utf-8\n  Cache-Control: no-cache"
	Str.join_with(immutable.concat(manifests).concat(fresh).append(text_index), "\n\n")
}

main! : List(OsStr) => Try({}, _)
main! = |_args| {
	source = Path.read_utf8!("../index.yaml")?
	publications = prepare(source)?
	guide = Path.read_utf8!("../docs/entry-template.md")?
	license = Path.read_utf8!("../LICENSE")?
	# Only these two directories contain generated files. Remove stale pages
	# and unused blocks before Signals copies public/ into the release.
	for folder in [Path.utf8("public/data"), Path.utf8("public/p")] {
		if Path.exists!(folder)? {
			Path.delete_all!(folder)?
		}
	}
	Path.create_all!(Path.utf8("public/${Catalog.object_root}"))?
	Path.create_all!("public/p")?
	write!({ name: "license.txt", content: license })?
	write!({ name: "p/contribute.html", content: Page.contribute(guide).to_str() })?
	write!({ name: "p/contribute.md", content: guide })?
	for publication in publications {
		if !publication.project.details.is_empty() {
			write!({ name: Catalog.object_path(publication.project.details), content: publication.fragment.to_str() })?
		}
		write!({ name: Llm.path(publication.project), content: publication.markdown.to_str() })?
		write!({ name: publication.project.path, content: publication.page.to_str() })?
	}
	projects = ordered_projects(publications.map(|publication| publication.project))
	matches = |scope| match scope {
		All => projects
		Only(kind) => projects.keep_if(|project| project.kind == kind)
	}
	counts = Catalog.scopes.fold(
		Dict.empty(),
		|acc, scope| acc.insert(Catalog.category(scope).slug, matches(scope).len()),
	)
	for scope in Catalog.scopes {
		publish_scope!(
			matches(scope),
			{
				counts,
				scope,
			},
		)?
	}
	for document in Llm.catalogue(projects) {
		write!(document)?
	}
	write!({ name: "_headers", content: cache_headers() })?
	Stdout.line!("Built ${projects.len().to_str()} entries")?
	Ok({})
}

## Default titles preserve the publisher path.
expect {
	projects = prepare("- url: https://example.org/a/json\n  kind: package\n  summary: Parse JSON\n  tags: [json]")?
	projects.first()?.project.title == "example.org/a/json"
}

## Unrecognized kinds cannot become file paths.
expect {
	source = "- url: https://example.org/a\n  kind: other\n  summary: Example\n  tags: [demo]"
	match prepare(source) {
		Err(UnknownScope("other")) => True
		_ => False
	}
}

## Duplicate URL submissions fail before any pages are written.
expect {
	row = "- url: https://example.org/a\n  kind: package\n  summary: Example\n  tags: [demo]"
	match prepare("${row}\n${row}") {
		Err(DuplicatePath(_)) => True
		_ => False
	}
}

## Reject unknown fields instead of silently omitting them.
expect prepare("- url: https://example.org/\n  kind: resource\n  summary: Demo\n  tags: [demo]\n  typo: bad").is_err()

## Entry URLs must use HTTPS.
expect prepare("- url: http://example.org/\n  kind: resource\n  summary: Demo\n  tags: [demo]").is_err()

## A tag contributes at most one vote for the sidebar on each project.
expect prepare("- url: https://example.org/\n  kind: resource\n  summary: Demo\n  tags: [web, web]").is_err()

## A prefix comes before a longer title regardless of ASCII case.
expect alphabetical("ROc", "roc-parser") == Before

## Publisher takes precedence over category, then titles sort within a category.
expect {
	entry = prepare("- url: https://example.org/a\n  kind: package\n  summary: Parse JSON\n  tags: [json]")?.first()?.project
	rows = ordered_projects([
		{ ..entry, title: "A", kind: Showcase },
		{ ..entry, title: "b" },
		{ ..entry, title: "Z", kind: Resource, url: "https://github.com/roc-lang/roc" },
		{ ..entry, title: "D", kind: Platform },
		{ ..entry, title: "a" },
	])
	rows.map(|row| row.title) == ["Z", "D", "a", "b", "A"]
}

## A title, a similar owner or a link to the Roc documentation cannot grant a badge.
expect {
	entry = prepare("- url: https://github.com/roc-lang-tools/demo\n  kind: package\n  title: roc-lang/demo\n  docs: https://github.com/roc-lang/roc\n  summary: Demo\n  tags: [demo]")?.first()?.project
	!Catalog.is_official(entry) and !Catalog.is_official({ ..entry, url: "https://example.org/roc-lang/demo" }) and
		Catalog.is_official({ ..entry, url: "https://github.com/roc-lang/roc/tree/main/docs/langref" })
}

## The excerpt strips Markdown and leaves the search text unchanged.
expect {
	entry = "- url: https://example.org/a\n  kind: package\n  summary: Parse JSON\n  tags: [json]"
	short = prepare(entry)?.first()?
	long = prepare("${entry}\n  description: |-\n    Read a `widget`")?.first()?
	short.project.details.is_empty() and long.project.preview == "Read a widget" and
		Catalog.search_line(short.project) == Catalog.search_line(long.project) and
			long.fragment.to_str() == "<p>Read a <code>widget</code></p>" and long.page.to_str().contains(long.fragment.to_str())
}

## Projects sharing a display name keep separate Markdown pages and publisher links.
expect {
	source =
		\\- url: https://example.org/alice/data
		\\  kind: package
		\\  title: Data
		\\  tags: [csv]
		\\  summary: Read CSV
		\\  docs: https://example.org/alice/docs
		\\  description: |-
		\\    ```roc
		\\    value = "<x>"
		\\    ```
		\\- url: https://example.org/bob/data
		\\  kind: package
		\\  title: Data
		\\  tags: [json]
		\\  summary: Read JSON
	match prepare(source)? {
		[alice, bob] => {
			has_docs = alice.markdown.to_str().contains("Documentation <https://example.org/alice/docs>") and !bob.markdown.to_str().contains("Documentation")
			has_code = alice.markdown.to_str().contains("```roc\nvalue = \"<x>\"\n```")
			has_project = bob.markdown.to_str().contains("Project <https://example.org/bob/data>")
			Llm.path(alice.project) != Llm.path(bob.project) and has_docs and has_code and has_project
		}
		_ => False
	}
}
