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
		publisher = if (Catalog.is_official(listing)) "Official " else ""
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
			\\${publisher}Roc ${kind} (${topics})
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

	## Keep official and community title ranges separate within each kind.
	catalogue : List(Catalog.Project) -> List(Document)
	catalogue = |projects| {
		introduction =
			\\# Roc Awesome
			\\
			\\> A community index of projects for the current Roc compiler.
			\\
			\\Official entries come from github.com/roc-lang/ and appear first in each category.
			\\Choose a category or title range to see project summaries and tags.
			\\Follow a project title in that list for the full entry and examples.
			\\Use the publisher's complete URL to distinguish projects with the same name.
			\\Replace URL placeholders in app headers with release URLs from the publishers.
			\\Check the publisher's documentation for compiler requirements.
			\\Contributors supply the examples. The directory does not run them.
		var $sections = [introduction]
		var $files = []
		for kind in Catalog.kinds {
			entries = projects.keep_if(|candidate| candidate.kind == kind)
			if !entries.is_empty() {
				section = group_by_title(entries, Catalog.category(Only(kind)).label)
				$files = $files.concat(section.files)
				$sections = $sections.append(section.heading)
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
	official_count = entries.keep_if(Catalog.is_official).len()
	while $start < entries.len() {
		official = $start < official_count
		end = if (official) official_count else entries.len()
		len = if (end - $start < group_size) end - $start else group_size
		group = entries.sublist({ start: $start, len })
		first = group.first() ?? crash "nonempty group starts within the catalogue"
		last = group.last() ?? crash "nonempty group has a final project"
		count = group.len().to_str()
		kind = label.with_ascii_lowercased()
		batch = if (official) official_count else entries.len() - official_count
		publisher = if (official) "Official" else "Community"
		caption = if official_count > 0 and group.len() == batch {
			"${publisher} ${kind} (${count})"
		} else if group.len() == 1 {
			plain(first.title)
		} else if entries.len() == group.len() {
			"All ${count} ${kind}"
		} else {
			range = "${plain(first.title)} through ${plain(last.title)}"
			if (official_count > 0) "${publisher} ${kind} (${count}), ${range}" else "${range} (${count} ${kind})"
		}
		content = "# Roc ${label}\n\n${Str.join_with(group.map(row), "\n")}\n"
		digest = Crypto.SHA256.hash(content.to_utf8()).to_hex()
		name = "${Catalog.object_root}/${digest}.md"
		$files = $files.append({ name, content })
		$links = $links.append("- [${caption}](${name})")
		$start = $start + len
	}
	{ heading: "## ${label}\n\n${Str.join_with($links, "\n")}", files: $files }
}

row : Catalog.Project -> Str
row = |listing| {
	topics = Str.join_with(listing.tags.map(plain), ", ")
	badge = if (Catalog.is_official(listing)) " **Official**" else ""
	"- [${plain(listing.title)}](../../${Llm.path(listing)})${badge} ${plain(listing.summary)} (${topics}) <${listing.url}>"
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
		keywords: [],
	}
	files = Llm.catalogue(List.repeat(listing, group_size + 1))
	match files {
		[first, last, root] => {
			digest = Crypto.SHA256.hash(last.content.to_utf8()).to_hex()
			has_group = last.name == "${Catalog.object_root}/${digest}.md" and last.content == "# Roc Packages\n\n- [Example](../../p/7.md) Read dates. (dates) <https://example.org/user/calendar>\n"
			has_links = root.content.contains("[Example through Example (48 packages)](${first.name})") and root.content.contains("[Example](${last.name})")
			has_index = root.name == "llms.txt" and !root.content.contains("## Resources")
			first.name != last.name and has_group and has_links and has_index
		}
		_ => False
	}
}
