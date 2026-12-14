# A discovery index for Roc

Spike · 14 December 2026

The index helps people find projects for the current Roc compiler and get to
the publisher's instructions. Contributors maintain a single `index.yaml` by
pull request. The website build reads that file with roc-parser and prepares
the search index and detail pages from the submitted content.
It needs no access to project repositories, package bundles or release APIs.

## What an entry means

A listing says someone has a useful Roc project or resource to share. It
carries no claim about build success, compiler compatibility, quality or
maintenance. Projects for the old Rust compiler are outside the index. A
project that has migrated can link to its current work.

**Use the publisher's URL as the key.** Show the host and full path prominently
on every package and platform result and make them searchable. For example,
`https://example.org/alice/json` and `https://example.org/bob/json` can both
appear as “JSON”. Neither publisher gets exclusive use of `json`, a preferred
search position or a short route reserved for their project. The build gives
each detail page a stable filename based on the full URL. Changing the URL
changes the permalink.

Choose an existing, durable page for the specific project. Preserve path case
and any meaningful fragment. A repository, project site or documentation page
can all work. The URL identifies a listing. Roc uses the actual
[dependency URL and content hash](https://www.roc-lang.org/docs/stable/langref/packages/)
when someone uses a published bundle, and the consumer chooses their own
shorthand. Send readers to the publisher for that URL.

Two cases from the [current list](../README.md) illustrate why this matters.

- [Gregorian](https://cdn.jasperwoudenberg.com/gregorian.html) and
  [RVN](https://cdn.jasperwoudenberg.com/rvn.html) share a source repository.
  Their publisher [chose separate landing pages](https://github.com/lukewilliamboswell/roc-awesome/commit/1af7eb0).
  Each page makes a useful entry.
- [Graph Layout and Mermaid](https://github.com/lukewilliamboswell/roc-graph-layout/releases/tag/0.4.0)
  ship together as separate packages. The repository page and its
  [Mermaid section](https://github.com/lukewilliamboswell/roc-graph-layout#mermaid-diagrams)
  give readers two useful destinations. If a project has only one shared
  destination, describe the components together until they have distinct links.

## What we ask contributors to write

| Required field | What readers get |
| --- | --- |
| `url` | The publisher's full project URL, which identifies the entry and opens the starting page. |
| `kind` | A filter for `platform`, `package`, `resource` or `showcase`. Tools and templates are resources. |
| `summary` | One sentence describing a concrete task or use case. |
| `tags` | Reusable topics for tasks, technologies and formats. |

Optional fields should earn their place on a result.

| Optional field | When it helps |
| --- | --- |
| `title` | A familiar display name or article title when the URL alone is hard to read. Titles may repeat. |
| `keywords` | Specific search terms that would add clutter to the topic picker. |
| `docs` | Direct link to a guide or API reference. |
| `examples` | Direct link to a worked example, live demo or project page showing the output. |
| `source` | Source repository when it differs from the starting page. |
| `description` | A short preview on the card and the complete prose and examples when expanded. |

See the [entry template and editing guide](entry-template.md) for examples
and a prompt contributors can give an AI assistant.

## Topics and search terms

The first pass gave 99 projects 222 tags. Of those tags, 114 appeared
once. A rare topic can still be valuable. Someone looking for a CSV
reader benefits from a `csv` filter even if the directory has one today.
On the other hand, separate filters for `dates`, `time` and `calendar`
made people look in three places for the same libraries.

The design borrows the distinction between categories and keywords from
[Cargo’s manifest](https://doc.rust-lang.org/cargo/reference/manifest.html#the-keywords-field).
We keep the project kind separate from both. The
[W3C SKOS primer](https://www.w3.org/TR/skos-primer/#seclabel) describes
preferred and alternative labels for a concept. We use that convention
in a small table in [Topics.roc](../site/Topics.roc).

| Decision | Example |
| --- | --- |
| What is this entry? | Choose one kind such as `package`. |
| What would a reader want to filter by? | Use `database` and `postgres` for a PostgreSQL client. |
| Is this another name for the same topic? | Map `postgresql` to `postgres` for search and topic lookup. |
| Is the term specific to one project? | Put `splitmix64` in the generator’s optional search keywords. |

The picker groups 90 preferred topics under 11 headings. Headings help
readers scan. They do not add tags or change results. Filtering by a tag
matches that exact tag. An alias or keyword can match a text query without
creating a new filter. Reviewers can add aliases when a second spelling
keeps appearing, as in [Stack Overflow’s tag synonym system](https://stackoverflow.com/help/privileges/suggest-tag-synonyms).
Keep related topics distinct if they answer different questions. A reader
who needs a SQLite driver would get poor results if `sqlite` were treated
as a synonym for `database`.

## How the design shapes contributions

- **Reward clear explanations.** Search the submitted URL, title, summary,
  tags, aliases and keywords. Extra prose and repeated keywords should never
  boost a result.
- **Identify the publisher.** Results show projects published under
  `github.com/roc-lang/` first, with a star and an Official badge. Within
  each group the directory shows platforms, packages, resources and
  showcases, then sorts by title within each kind. The badge identifies
  the GitHub organisation and makes no compatibility claim.
- **Make good documentation easy to reach.** Put the supplied docs and examples
  links on the expanded card and the detail page. An author can improve their own guide or release
  instructions without updating the index every time they publish.
- **Include useful details in context.** A platform summary can describe the
  experience it provides. A package that requires a particular platform
  should say so in its summary. Omission makes no compatibility claim.
- **Keep the maintenance cost small.** During the initial research, 314 of
  390 module names across 53 package headers were absent from the corresponding
  README bullets. A few distinctive search terms such as `ofx` for
  [roc-parser](https://github.com/lukewilliamboswell/roc-parser) can help.
  Maintaining a complete list of exports would duplicate the package docs.

Leave out versions, bundle URLs, dependency graphs, capability matrices,
build badges, activity scores, stars and downloads. The index never crawls
upstream, extracts metadata, downloads packages or runs a compiler against
them. Human review covers relevance, descriptions and duplicates.

## Format and app

YAML lets a contributor add a block without editing a neighbouring entry.
The [roc-parser YAML guide](https://github.com/lukewilliamboswell/roc-parser/blob/main/docs/yaml.adoc)
documents the subset we need. A top-level sequence maps to a Roc list of
records. `Yaml.decode_str` can read it directly, with `Try(Str, [Missing])`
for omitted links and titles. Literal blocks preserve paragraph breaks.

### Code examples

Keep examples alongside the prose they illustrate. At build time, use
[roc-parser's Markdown parser](https://github.com/lukewilliamboswell/roc-parser/blob/main/docs/markdown.adoc)
to read paragraphs, inline code and fenced code blocks in `description`.
For fences marked `roc`, use [RocSyntax.tokenize_str and highlight_category](https://github.com/lukewilliamboswell/roc-parser/blob/main/docs/roc-syntax.adoc)
to style the original text by token. This works for partial snippets and
requires no dependency downloads, compilation or execution of the example.

Emit escaped text in `pre` and `code` with themed spans. Keep whitespace
and comments intact so **Copy code** copies just the source. Use plain code
for other languages or if highlighting fails. Omit raw HTML and embedded
images. Reuse the same highlighted output on the expanded card and the detail page.

## Scaling to thousands of entries

Keep the catalogue text-only. Authors can link to visual examples on their
own sites. The index stores no images and makes no requests to those sites
when a reader searches or opens a listing.

Each kind has a manifest containing the first 12 cards, counts, up to
ten common topics for that kind and ordered SHA-256 hashes. Each hash names a file under
`data/objects/`. A card block holds up to 96 summaries, and a search file
holds up to 384 lines of normalized text. The line number across these files
identifies a card within one manifest.

- Browsing starts with the manifest and fetches a card block when needed.
- Each card includes up to two lines from the first paragraph. The build
  limits the preview to about 180 UTF-8 bytes and strips Markdown formatting.
  Opening a card fetches one HTML fragment with links and highlighted code.
  The app checks the fragment against the digest on the card before displaying it.
- **All topics** loads the tag list for the current kind and groups it by subject.
  The full list of 90 topics takes 955 bytes before compression.
  The picker searches this list locally. Kinds with ten topics or fewer
  already have all their topics in the manifest.
- Typing a query starts a global search. Selecting a kind or topic then
  narrows the results. The first query or tag filter loads search files in
  parallel with `Engine.gather`. A kind with at most 12 entries can search
  its manifest directly. The app waits for all search files to report
  accurate counts. A failed file offers a retry.
- Subsequent keystrokes reuse the search text. Only blocks containing visible
  results are requested. The browser can reuse unchanged files across visits.
  Reordering entries can change multiple blocks. A description-only edit
  leaves the search files unchanged.

### Measurements from the spike

The following sizes are uncompressed bytes, excluding the app shell, Wasm
and runtime. The larger fixture used unique titles and URLs, three tags and
about 2 KiB of description on every fourth package.

| Catalogue | Source YAML | Initial manifest | Largest search file | All search text |
| --- | ---: | ---: | ---: | ---: |
| 99 entries before editing | 22,131 | 2,978 | 12,518 | 12,518 |
| Same 99 with short descriptions | 52,346 | 3,265 | 14,188 | 14,188 |
| Same 99 with expanded descriptions and 221 topics | 88,325 | 3,867 | 17,783 | 17,783 |
| Same 99 with card previews and detail hashes | 88,325 | 7,098 | 17,783 | 17,783 |
| Same 99 with four categories and official projects first | 88,572 | 7,110 | 17,909 | 17,909 |
| Same 99 with app examples, curated topics and search terms | 90,313 | 7,010 | 18,014 | 18,014 |
| 10,000 synthetic packages | 7,323,060 | 11,928 | 57,055 | 1,485,533 |

All 99 detail pages have descriptions. Eleven include a Roc app and one shows a Raven file.
The preview and digest add 3,231 bytes to the initial manifest. The search
files stay the same size. The Markdown export uses separate files that the
browser app never requests.

In a local Chrome test with compression and immutable caching enabled, a
cold search for `9999` fetched 27 search files and one card block. The
response bodies totalled 1,489,449 bytes before compression and 113,673
bytes with gzip. Searching for `8888` needed one more card block. Returning
to `9999` made zero catalogue requests. Reloading revalidated the manifest
and reused all the hashed objects.

The earlier single-file prototype fetched 2,444,520 uncompressed bytes for
the first global search. The split trades more round trips for smaller
requests and finer cache reuse. The synthetic text repeats heavily, so
compression on real projects will differ. These local tests do not predict
latency on a mobile connection. Measure cold searches on the deployment
host before tuning the block sizes.
