import cli.Url
import Catalog
import Page

## Markdown for readers without a browser. Only the description is authored
## as Markdown. Titles, summaries and tags stay on a single line.
Llm :: Str.{
	path : Catalog.Project -> Str
	path = |listing| listing.path.replace_first(".html", ".md")

	project : Catalog.Project, { links : Page.Links, description : Str } -> Llm
	project = |listing, { links, description }| {
		kind = Catalog.category(Only(listing.kind)).slug
		topics = Str.join_with(listing.tags.map(plain), ", ")
		references = Str.join_with(
			[
				"- Project <${links.project.to_str()}>",
				reference("Documentation", links.docs),
				reference("Examples", links.examples),
				reference("Source", links.source),
			].keep_if(|line| !line.is_empty()),
			"\n",
		)
		heading =
			\\# ${plain(listing.title)}
			\\
			\\Roc ${kind} (${topics})
			\\
			\\${plain(listing.summary)}
			\\
			\\${references}
		body = if (description.trim().is_empty()) "" else "\n\n${description}"
		Llm.("${heading}${body}\n")
	}

	to_str : Llm -> Str
	to_str = |Llm.(text)| text

	Document : { name : Str, content : Str }

	## The caller supplies projects sorted by title. Each project appears in
	## one kind only, even though the app also publishes an all-projects view.
	catalogue : List(Catalog.Project) -> List(Document)
	catalogue = |projects| {
		introduction =
			\\# Roc Awesome
			\\
			\\> A community index of projects for the current Roc compiler.
			\\
			\\Choose a category or title range to see project summaries and tags.
			\\Follow a project title in that list for the full entry and examples.
			\\Use the publisher's complete URL to distinguish projects with the same name.
			\\Check the publisher's documentation for release URLs and compiler requirements.
			\\Contributors supply the examples. The directory does not run them.
		var $sections = [introduction]
		var $files = []
		for scope in Catalog.scopes {
			match scope {
				All => {}
				Only(kind) => {
					entries = projects.keep_if(|candidate| candidate.kind == kind)
					if !entries.is_empty() {
						section = group_by_title(entries, Catalog.category(scope).label)
						$files = $files.concat(section.files)
						$sections = $sections.append(section.heading)
					}
				}
			}
		}
		$sections = $sections.append("## Contributing\n\n- [How to add or update a listing](p/contribute.md)")
		$files.append({ name: "llms.txt", content: "${Str.join_with($sections, "\n\n")}\n" })
	}
}

group_size = 48.U64

group_by_title : List(Catalog.Project), Str -> { heading : Str, files : List(Llm.Document) }
group_by_title = |entries, label| {
	var $files = []
	var $links = []
	var $start = 0.U64
	while $start < entries.len() {
		group = entries.sublist({ start: $start, len: group_size })
		first = group.first() ?? crash "nonempty group starts within the catalogue"
		last = group.last() ?? crash "nonempty group has a final project"
		count = group.len().to_str()
		kind = label.with_ascii_lowercased()
		caption = if group.len() == 1 {
			plain(first.title)
		} else if entries.len() == group.len() {
			"All ${count} ${kind}"
		} else {
			"${plain(first.title)} through ${plain(last.title)} (${count} ${kind})"
		}
		content = "# Roc ${label}\n\n${Str.join_with(group.map(row), "\n")}\n"
		digest = Crypto.SHA256.hash(content.to_utf8()).to_hex()
		name = "${Catalog.object_root}/${digest}.md"
		$files = $files.append({ name, content })
		$links = $links.append("- [${caption}](${name})")
		$start = $start + group_size
	}
	{ heading: "## ${label}\n\n${Str.join_with($links, "\n")}", files: $files }
}

row : Catalog.Project -> Str
row = |listing| {
	topics = Str.join_with(listing.tags.map(plain), ", ")
	"- [${plain(listing.title)}](../../${Llm.path(listing)}) ${plain(listing.summary)} (${topics}) <${listing.url}>"
}

reference : Str, Try(Url, [Missing]) -> Str
reference = |label, link| match link {
	Ok(url) => "- ${label} <${url.to_str()}>"
	Err(Missing) => ""
}

plain : Str -> Str
plain = |text| text
	.replace_each("\r", " ")
	.replace_each("\n", " ")
	.replace_each("\\", "\\\\")
	.replace_each("[", "\\[")
	.replace_each("]", "\\]")
	.replace_each("&", "&amp;")
	.replace_each("<", "&lt;")
	.replace_each(">", "&gt;")
	.replace_each("*", "\\*")
	.replace_each("`", "\\`")

## A tag or title cannot start a second link or a new section.
expect plain("A](x) [B\n## More") == "A\\](x) \\[B ## More"

## The final partial group has its own digest and both links resolve from the root.
expect {
	listing : Catalog.Project
	listing = {
		title: "Example",
		kind: Package,
		path: "p/7.html",
		summary: "Read dates.",
		preview: "",
		details: "",
		url: "https://example.org/user/calendar",
		tags: ["dates"],
	}
	files = Llm.catalogue(List.repeat(listing, group_size + 1))
	match files {
		[first, last, root] => {
			digest = Crypto.SHA256.hash(last.content.to_utf8()).to_hex()
			has_group = last.name == "${Catalog.object_root}/${digest}.md" and last.content == "# Roc Packages\n\n- [Example](../../p/7.md) Read dates. (dates) <https://example.org/user/calendar>\n"
			has_links = root.content.contains("[Example through Example (48 packages)](${first.name})") and root.content.contains("[Example](${last.name})")
			has_index = root.name == "llms.txt" and !root.content.contains("## Tools")
			first.name != last.name and has_group and has_links and has_index
		}
		_ => False
	}
}
