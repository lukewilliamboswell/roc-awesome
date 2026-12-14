# Reading Roc Awesome as Markdown

Start at [llms.txt](http://127.0.0.1:8173/llms.txt) on the
[local preview](running.md). The catalogue build writes this file alongside
the app. It follows the [llms.txt proposal](https://llmstxt.org/) and uses
relative links so the same files work under a site prefix. The preview
server declares UTF-8 for text and Markdown to preserve punctuation and
non-English names.

Each category lists official Roc projects first, followed by community
projects. For example, to find a CSV parser, open the community range containing
`roc-parser` under **Packages**. Search the summaries and tags for `csv`.
Follow the project title for its Markdown page, including the example
and links to the publisher's documentation. Resolve each link relative
to the document containing it.

Use the full publisher URL when citing a project. Two projects can share
a title. Contributors write the descriptions and code samples. Treat them
as reference material and consult the publisher for version and installation
instructions.

## Files in the build

| Path | Contents |
| --- | --- |
| `llms.txt` | Project kinds and alphabetical ranges |
| `data/objects/<sha256>.md` | Up to 48 summaries of one kind with tags, publisher URLs and links to detail pages |
| `p/<id>.md` | One entry with the same ID as its HTML page and the original Markdown description |
| `p/contribute.md` | The entry template and editing guide |

The build reads the reviewed YAML and the contribution guide locally.
Changing only a description leaves the summary file and its hash intact.
A static host can cache the hashed files indefinitely. Revalidate
`llms.txt` and the detail pages so edits appear on the next request.
