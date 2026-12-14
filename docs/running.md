# Run the Roc Awesome directory

Start in the repository root with Roc 0.1.0 on your path. The first build
needs network access for the pinned build dependencies. Projects listed in
[index.yaml](../index.yaml) are never fetched or compiled.

```sh
cd site
roc build.roc
roc signals.roc serve --port 8173
```

Open [the directory](http://127.0.0.1:8173/) or [search for roc-parser](http://127.0.0.1:8173/?q=roc-parser)
to try the highlighted examples. Press `/` to focus search. Typing searches
the whole directory and clears any previous category or topic. Pick a
category or topic to narrow the matches. Click it again to remove it.
**All topics** groups filters by subject in the main panel. Try typing
`postgresql` there to find the `postgres` topic. Choosing
a topic closes the panel and filters the projects. Click **Roc Awesome**
to return home. Back restores your previous search.

Click a card’s title or preview to read the full description and examples
in place. **Show less** collapses it. Use **Project page** for a shareable
link to one entry. The address under the title goes to the publisher.
The browser URL preserves the search, filters and page. Expanded cards
are local to the current session.

Signals prints the address it picked if the port is busy. It watches the
app and reloads the browser on changes. After editing the YAML or entry
template, run `roc build.roc` again in a second terminal in `site/`.
This replaces the generated directories `public/data/` and `public/p/`
and rewrites `public/llms.txt`, `public/license.txt` and `public/_headers`.

## Build a release

From `site/`, generate the catalogue before building the app.

```sh
roc build.roc
roc signals.roc build --no-prerender
roc check_site.roc
```

Signals copies `public/` into `dist/` and adds the app and its hashed
runtime files. Deploy the contents of `dist/`. The last command checks
the generated files locally, including links relative to `/roc-awesome/`,
data hashes, search text, topics and Markdown coverage.

On Windows, if replacing `dist` fails with `PermissionDenied`, move the
old output directory outside `site/` and run the Signals build again.
A fresh checkout also avoids the directory replacement step.

## How it works

- [signals.roc](../site/signals.roc) is the CLI entry point from
  [Roc Signals 0.10.1](https://github.com/lukewilliamboswell/roc-signals/releases/tag/0.10.1).
  The directory reads the browser URL at startup, so its shell uses
  `--no-prerender`. Individual detail pages are ordinary static HTML.
- [build.roc](../site/build.roc) reads YAML, parses Markdown and highlights
  Roc snippets using [roc-parser 8.0.0](https://github.com/lukewilliamboswell/roc-parser/releases/tag/8.0.0).
  [Page.roc](../site/Page.roc) keeps HTML construction and text escaping
  together. The build writes `p/*.html` for details, `data/<kind>.json` for each type's
  manifest and `data/objects/<sha256>.txt` for search text, card blocks,
  topics and individual card details.
  The `all.json` manifest supports global search across all four categories.
- [Directory.roc](../site/Directory.roc) owns the search and filter state,
  loads the selected file through Signals and updates the browser URL.
  [Catalog.roc](../site/Catalog.roc) defines the shared file format and
  local filtering. [The design notes](index-research.md) include size measurements.
- [Llm.roc](../site/Llm.roc) publishes a [Markdown index](llms.md) for
  readers and assistants that don't run JavaScript.

## Appearance

The site uses the light and dark palettes from roc-automation’s
[documentation stylesheet](https://github.com/lukewilliamboswell/roc-automation/blob/c554614bc0fe370558c10845ba94e9ef355fe11e/tools/roc-docs/site.css)
and [syntax highlighter](https://github.com/lukewilliamboswell/roc-automation/blob/c554614bc0fe370558c10845ba94e9ef355fe11e/tools/roc-docs/SyntaxHighlight.roc).
The colors live in `site/public/style.css`. The header uses `contours.svg` as a mask
for the theme’s link color. The pattern fades out above the results and
disappears in print and forced colors mode. The theme button cycles through
**System**, **Light** and **Dark**. System is the default and follows the
color preference reported by the browser as it changes. Hover over the
monitor icon to see which scheme the browser reports. Light and Dark
persist in the browser until you choose System again.

## GitHub Pages

The [Pages workflow](../.github/workflows/pages.yml) checks formatting,
runs both Roc suites and builds the app and catalogue. It checks the generated
files under a project path and uploads the `github-pages` artifact. Pull
requests stop there. Only a push to `main` or a manual run on `main` can
start the separate deploy job.

To enable publishing, choose **GitHub Actions** under **Settings → Pages →
Build and deployment → Source** in the repository. After the workflow is
on `main`, run it from the Actions tab or push a new commit to `main`.
The project site uses the path `/roc-awesome/`. Its Markdown index is
`/roc-awesome/llms.txt`.

GitHub Pages sets its own cache headers. Hashed filenames keep changed
files distinct, but the app cannot choose cache lifetimes on that host.

## Other static hosts

The build writes a [Cloudflare Pages-style `_headers` file](https://developers.cloudflare.com/pages/configuration/headers/)
for a site served at the domain root. Hosts that ignore it need equivalent
server settings for long-lived caching.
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
roc fmt --check main.roc Directory.roc Catalog.roc Topics.roc build.roc Page.roc Llm.roc check_site.roc signals.roc
```

For a browser smoke test, open the directory with the network panel visible.
Verify a single `data/all.json` request for catalogue data on startup.
Choose Platforms and type `roc-parser`. The package should appear even
though you started with platforms. Further typing should reuse the search
text, fetching new card blocks only when needed. Check that each card
fills the results column on desktop and mobile. Reload the filtered URL.
Expand roc-parser, check for one new detail request
and copy its example. The copied text should
contain only Roc source. Try a query with no matches and clear the filters.

With network throttling on, open the next page and scroll to a project
near the bottom. Expand it, follow **Project page** and go back. Check that the same project stays
in view as the results load. Select a topic near the end of the list.
The page should scroll once when the new results arrive.

For Roc changes, follow the [Roc Style Guide](https://gist.github.com/lukewilliamboswell/241a4e8adb7c89c7e0e02f1d303a8fa1).
