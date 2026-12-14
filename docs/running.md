# Run the Roc Awesome directory

Start in the repository root with Roc 0.1.0 on your path. The first build
needs network access for the pinned build dependencies. Projects listed in
[index.yaml](../index.yaml) are never fetched or compiled. Python is only
used here as a local static file server.

```sh
cd site
roc signals.roc build --no-prerender
roc build.roc
python -m http.server 8173 --bind 127.0.0.1 --directory dist
```

Open [the directory](http://127.0.0.1:8173/) or [search for roc-parser](http://127.0.0.1:8173/?q=roc-parser)
to try the highlighted examples. Press `/` to focus search. Filter by kind
or tag. Choose **Compact list** to see more results at once. Copy the URL
to share the search, filters, page and view.

Run the commands in order. The Signals build replaces `site/dist/`.
The catalogue build fills it with data and static pages. After a YAML edit,
rerun `roc build.roc` from `site/` and refresh the browser. Use both steps
for a clean build after removing or moving a project, or changing the app
or its assets. Serve the contents of `site/dist/` over HTTP with the
appropriate MIME types for JavaScript modules and WebAssembly.

## How it works

- [signals.roc](../site/signals.roc) is the CLI entry point from
  [Roc Signals 0.10.1](https://github.com/lukewilliamboswell/roc-signals/releases/tag/0.10.1).
  The directory reads the browser URL at startup, so its shell uses
  `--no-prerender`. Individual detail pages are ordinary static HTML.
- [build.roc](../site/build.roc) reads YAML, parses Markdown and highlights
  Roc snippets using [roc-parser 8.0.0](https://github.com/lukewilliamboswell/roc-parser/releases/tag/8.0.0).
  [Page.roc](../site/Page.roc) keeps HTML construction and text escaping
  together. The build writes `p/*.html` for details, `data/<kind>.json` for each type's
  manifest and `data/objects/<sha256>.txt` for search text and card blocks.
  The `all` kind spans all entries.
- [Directory.roc](../site/Directory.roc) owns the search and filter state,
  loads the selected file through Signals and updates the browser URL.
  [Catalog.roc](../site/Catalog.roc) defines the shared file format and
  local filtering. [The design notes](index-research.md) include size measurements.

## Appearance

The site uses the light and dark palettes from roc-automation’s
[documentation stylesheet](https://github.com/lukewilliamboswell/roc-automation/blob/c554614bc0fe370558c10845ba94e9ef355fe11e/tools/roc-docs/site.css)
and [syntax highlighter](https://github.com/lukewilliamboswell/roc-automation/blob/c554614bc0fe370558c10845ba94e9ef355fe11e/tools/roc-docs/SyntaxHighlight.roc).
The colors live in `site/style.css`. The site uses installed fonts and
local SVGs. It starts with the browser’s color preference and remembers
a manual choice on that device.

## Caching on a static host

The build writes a [Cloudflare Pages-style `_headers` file](https://developers.cloudflare.com/pages/configuration/headers/)
for a site served at the domain root. Hosts that ignore it, including the
local Python server, need equivalent server settings for long-lived caching.
Adjust the paths when deploying under a prefix.

- Revalidate HTML, manifests and unversioned assets on each visit.
- Serve `data/objects/*` and `assets/*` with
  `Cache-Control: public, max-age=31536000, immutable`.
- Enable compression for text, JSON and Wasm. Upload new objects before
  switching manifests. Retain old objects during rollout so open tabs
  can still load files referenced by their copy of the manifest.

## Tests

From `site/`, run the following commands. Both test suites include the shared
catalogue tests.

```sh
roc test --opt=dev build.roc
roc test --opt=dev main.roc
roc fmt --check main.roc Directory.roc Catalog.roc build.roc Page.roc signals.roc
```

For a browser smoke test, open the directory with the network panel visible.
Verify a single `data/all.json` request for catalogue data on startup.
Choose Packages and type `parser`. Further typing should reuse the search
text, fetching new card blocks only when needed. Switch to **Compact list**
and confirm the view changes without another catalogue request. Reload
the filtered URL, open roc-parser and copy its example. The copied text should
contain only Roc source. Try a query with no matches and clear the filters.

For Roc changes, follow the [Roc Style Guide](https://gist.github.com/lukewilliamboswell/241a4e8adb7c89c7e0e02f1d303a8fa1).
