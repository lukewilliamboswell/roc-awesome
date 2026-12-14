import cli.Url
import parser.Markdown
import parser.RocSyntax
import Catalog

## The only producer of HTML for static pages. Keep raw strings behind this
## boundary so the publisher cannot pass unescaped fragments to a template.
Page :: Str.{
	Links : {
		project : Url,
		docs : Try(Url, [Missing]),
		examples : Try(Url, [Missing]),
		source : Try(Url, [Missing]),
	}

	## Render once for both the static page and the on-demand card.
	details : { links : Links, description : Str } -> Page
	details = |{ links, description }| {
		destinations = Str.join_with(
			[
				link("Documentation", links.docs),
				link("Examples", links.examples),
				link("Source", links.source),
			],
			"",
		)
		body = render(description).trim()
		if destinations.is_empty() {
			Page.(body)
		} else {
			Page.("<div class=\"links\">${destinations}</div>\n${body}")
		}
	}

	## Keep the first prose paragraph short even when an author writes a long one.
	preview : Str -> Str
	preview = |description| {
		for block in Markdown.parse_str(description, {}) {
			match block {
				Paragraph(nodes) => {
					text = plain(nodes).trim().replace_each("\n", " ")
					if !text.is_empty() {
						if text.count_utf8_bytes() <= 180 {
							return text
						}
						start = Str.from_utf8_lossy(text.to_utf8().take_first(180))
						words = start.split_on(" ").drop_last(1)
						return if (words.is_empty()) "" else "${Str.join_with(words, " ")}…"
					}
				}
				_ => {}
			}
		}
		""
	}

	project : Catalog.Project, Page -> Page
	project = |listing, extra| {
		title = escape(listing.title)
		url = escape(listing.url)
		kind = Catalog.category(Only(listing.kind)).slug
		badge = if (Catalog.is_official(listing)) "<span class=\"official\" title=\"Published by roc-lang on GitHub\">★ Official</span>" else ""
		tags = Str.join_with(listing.tags.map(topic_link), "")
		content =
			\\<div class="metadata"><span class="kind">${kind}</span>${badge}<div class="tags">${tags}</div></div>
			\\<h1>${title}</h1>
			\\<a class="url" href="${url}">${url}</a>
			\\<p class="intro">${escape(listing.summary)}</p>
			\\${extra.to_str()}
		document({ title, content, markdown: listing.path.drop_prefix("p/").replace_first(".html", ".md") })
	}

	contribute : Str -> Page
	contribute = |guide| {
		intro = guide.split_first("## Writing and updating entries").map_ok(|parts| parts.before) ?? guide
		body = render(intro).replace_first("<h2>", "<h1>").replace_first("</h2>", "</h1>")
		repository = link("Open the repository", Ok(repository_url))
		document({
			title: "Contribute",
			markdown: "contribute.md",
			content: "${body}<div class=\"links\">${repository}</div>",
		})
	}

	to_str : Page -> Str
	to_str = |Page.(html)| html
}

repository_url : Url
repository_url = "https://github.com/lukewilliamboswell/roc-awesome"

# Extract just the encoded query so the link also works under a site prefix.
topic_link : Str -> Str
topic_link = |tag| match repository_url.append_query_param("tag", tag).query() {
	Some(query) => "<a href=\"../?${escape(query)}\">${escape(tag)}</a>"
	None => escape(tag)
}

document : { title : Str, content : Str, markdown : Str } -> Page
document = |{ title, content, markdown }| {
	html =
		\\<!doctype html>
		\\<html lang="en">
		\\<head>
		\\<meta charset="utf-8">
		\\<meta name="color-scheme" content="light dark">
		\\<meta name="viewport" content="width=device-width, initial-scale=1">
		\\<title>${title} · Roc Awesome</title>
		\\<link rel="stylesheet" href="../style.css">
		\\<link rel="icon" href="../favicon.svg">
		\\<link rel="describedby" href="../llms.txt">
		\\<link rel="alternate" type="text/markdown" href="${escape(markdown)}">
		\\<script src="../ui.js"></script>
		\\</head>
		\\<body>
		\\<header>
		\\<a class="brand" href="../">Roc Awesome</a>
		\\<nav><a href="https://www.roc-lang.org/">Roc</a>
		\\<a href="${repository_url.to_str()}">GitHub</a>
		\\<button class="theme" aria-label="Toggle color theme"></button>
		\\</nav></header>
		\\<main class="detail">${content}</main>
		\\<footer>
		\\<span>© 2022–2026 Luke Boswell and contributors</span>
		\\<a href="./contribute.html">Add a project</a>
		\\<a href="../llms.txt">llms.txt</a>
		\\<a href="../license.txt">UPL 1.0</a>
		\\</footer>
		\\</body></html>
	Page.(html)
}

escape : Str -> Str
escape = |text| text
	.replace_each("&", "&amp;")
	.replace_each("<", "&lt;")
	.replace_each(">", "&gt;")
	.replace_each("\"", "&quot;")

link : Str, Try(Url, [Missing]) -> Str
link = |label, destination| match destination {
	Ok(url) => "<a class=\"out\" href=\"${escape(url.to_str())}\">${escape(label)}</a>"
	Err(Missing) => ""
}

highlight : Str -> Str
highlight = |source| {
	lexed = RocSyntax.tokenize_str(source)
	if lexed.status == Limited {
		return escape(source)
	}
	var $parts = []
	for token in lexed.tokens {
		bytes = lexed.source.sublist({ start: token.start, len: token.end - token.start })
		text = match Str.from_utf8(bytes) {
			Ok(value) => escape(value)
			Err(_) => {
				return escape(source)
			}
		}
		styled = |name| "<span class=\"${name}\">${text}</span>"
		part = match RocSyntax.highlight_category(token.kind) {
			CommentText => styled("comment")
			TypeName => styled("type")
			ReservedWord => styled("keyword")
			StringText => styled("string")
			NumericLiteral => styled("number")
			Symbol => styled("symbol")
			Name => styled("name")
			InvalidText => styled("invalid")
			Trivia => text
		}
		$parts = $parts.append(part)
	}
	Str.join_with($parts, "")
}

plain : List(Markdown.Inline) -> Str
plain = |nodes| Str.join_with(
	nodes.map(
		|node| match node {
			Text(text) => text
			InlineCode(code) => code
			Emphasis(children) | Strong(children) | Strikethrough(children) => plain(children)
			Link(anchor) => plain(anchor.label)
			HardBreak => " "
			Image(_) | HtmlInline(_) => ""
		},
	),
	"",
)

inline_html : List(Markdown.Inline) -> Str
inline_html = |nodes| {
	parts = nodes.map(
		|node| match node {
			Text(text) => escape(text)
			InlineCode(code) => "<code>${escape(code)}</code>"
			Emphasis(children) => "<em>${inline_html(children)}</em>"
			Strong(children) => "<strong>${inline_html(children)}</strong>"
			Strikethrough(children) => "<s>${inline_html(children)}</s>"
			Link(anchor) => inline_html(anchor.label)
			HardBreak => "<br>"
			Image(_) | HtmlInline(_) => ""
		},
	)
	Str.join_with(parts, "")
}

render : Str -> Str
render = |description| {
	blocks = Markdown.parse_str(description, {}).map(
		|block| match block {
			Paragraph(nodes) => "<p>${inline_html(nodes)}</p>"
			Heading(heading) => "<h2>${inline_html(heading.content)}</h2>"
			Code(code) => {
				snippet = match code.info.trim() {
					"roc" if code.pre.starts_with("app [") => { label: "Roc app", body: highlight(code.pre) }
					"rvn" => { label: "Raven", body: highlight(code.pre) }
					"roc" => { label: "Roc", body: highlight(code.pre) }
					"sh" => { label: "Shell", body: escape(code.pre) }
					"yaml" => { label: "YAML", body: escape(code.pre) }
					_ => { label: "Code", body: escape(code.pre) }
				}
				hint = if snippet.label == "Roc app" and code.pre.contains(" URL>") {
					"<small>Replace the URL placeholders with the publishers’ release URLs.</small>"
				} else ""
				\\<div class="snippet">
				\\<div>${snippet.label}<button type="button">Copy code</button></div>
				\\<pre><code>${snippet.body}</code></pre>${hint}</div>
			}
			_ => ""
		},
	)
	Str.join_with(blocks, "\n")
}

## Preview prose excludes fences and later paragraphs and keeps link labels.
expect Page.preview("```roc\nx = 1\n```\n\nSee **[the parser](https://example.org)** for `CSV`.\n\nMore.") == "See the parser for CSV."

## Cut at a word boundary, including when the byte limit falls inside a character.
expect {
	text = Page.preview(Str.repeat("áé ", 35).concat("a 🍊 tail"))
	text.ends_with("a…") and text.count_utf8_bytes() < 181
}

## Highlighting preserves whitespace, UTF-8 text and HTML punctuation.
expect {
	actual = highlight("import pf.Html\n# <Roc> & café")
	expected =
		\\<span class="keyword">import</span> <span class="name">pf</span><span class="symbol">.</span><span class="type">Html</span>
		\\<span class="comment"># &lt;Roc&gt; &amp; café</span>
	actual == expected
}

## Inline markup and escaped text are distinct.
expect render("This is `code` & text.") == "<p>This is <code>code</code> &amp; text.</p>"

## A code fence copies only its text and escapes literal markup.
expect {
	actual = render("```txt\n<tag>\n```")
	expected =
		\\<div class="snippet">
		\\<div>Code<button type="button">Copy code</button></div>
		\\<pre><code>&lt;tag&gt;
		\\</code></pre></div>
	actual == expected
}

## Markdown cannot inject inline tags, embeds or raw HTML blocks.
expect render("<b>inline</b> ![figure](image.png)\n\n<section>ignored</section>") == "<p>inline </p>\n"

## HTML attribute values and link text are escaped independently.
expect link("A & B", Ok("https://example.org/a?b=1&c=2")) == "<a class=\"out\" href=\"https://example.org/a?b=1&amp;c=2\">A &amp; B</a>"

## A topic containing a query delimiter still selects just one topic.
expect topic_link("a&b") == "<a href=\"../?tag=a%26b\">a&amp;b</a>"
