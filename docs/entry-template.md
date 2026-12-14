# Add a project to Roc Awesome

Add your project to `index.yaml` and open a pull request. The directory
covers the current Roc compiler. Keep release and compatibility information
on the project site so a new release alone needs no edit here.

## Copy this block

Each entry in `index.yaml` starts with a dash. Replace the sample
values with the project's own information. The first four fields are required.
Choose one kind from `platform`, `package`, `resource` or `showcase`.
Keep the full URL, even when the title is unique.

```yaml
- url: "https://github.com/lukewilliamboswell/roc-signals"
  kind: "platform"
  summary: "Build interactive browser apps in Roc and WebAssembly."
  tags: ["web", "ui", "wasm", "reactive", "signals"]
  keywords: ["browser", "frontend"]
  title: "Roc Signals"
  docs: "https://lukewilliamboswell.github.io/roc-signals/docs/guide/"
  examples: "https://lukewilliamboswell.github.io/roc-signals/examples/"
```

Short entries work too. Use `source` when a separate repository link would
help readers.

```yaml
- url: "https://cdn.jasperwoudenberg.com/gregorian.html"
  kind: "package"
  summary: "Work with dates and times in the Gregorian calendar."
  tags: ["date-time", "formatting"]

- url: "https://exercism.org/tracks/roc"
  kind: "resource"
  summary: "Practice Roc with programming exercises."
  tags: ["learning", "exercises"]
```

## Choosing topics

Open **All topics** and look for the task someone wants to do. Pick a few
labels you would expect to see together on a results page. For a package
that writes Excel files, `documents` and `spreadsheets` work well. One
specific tag can be enough. Most entries use two to five.

Use lowercase tags with hyphens between words. Prefer the existing label
when two words mean the same thing. Searching for `postgresql` already
finds `postgres`. Use the optional `keywords` list for terms that help a
reader find this particular project but would make poor filters. Skip
words that already appear in the title, URL or summary.

## Optional description

Write for someone who hasn't heard of the project. Start with a problem
they might have, then show what goes in and what comes out. Explain any
unfamiliar terms. If a limitation could rule the project out, mention it
early. A short example often helps more than a list of functions.

For example, the roc-xlsx entry explains why writing text to a spreadsheet
keeps the leading zero in a postcode. This excerpt uses a fenced Roc block
so the site can highlight the code and offer a copy button. For an app,
include the header, imports and entry point. Write a short placeholder
like `<basic-cli URL>` for each dependency. Show an observable result.

````yaml
  description: |-
    `Xlsx.create` turns rows of text into an Excel workbook. It returns
    bytes you can save to disk or send as a download.

    The workbook has one sheet. All cells hold text, so the postcode
    for Darwin keeps its leading zero. This writer omits formulas and
    styles. This program writes `deliveries.xlsx` in the current directory.

    ```roc
    app [main!] {
        pf: platform "<basic-cli URL>",
        xlsx: "<roc-xlsx URL>",
    }

    import pf.OsStr
    import pf.Path
    import xlsx.Xlsx

    main! : List(OsStr) => Try({}, _)
    main! = |_args| {
        deliveries = Xlsx.create({
            headers: ["Town", "Postcode"],
            rows: [["Darwin", "0800"], ["Sydney", "2000"]],
        })
        Path.write_bytes!("deliveries.xlsx", deliveries)
    }
    ```
````

Keep the summary useful on its own. The card shows two lines of the first
paragraph, so start with a specific use case or example. Readers can
expand the card or open its project page for the full description.
Descriptions have no effect on search order. Leave installation steps and full
tutorials in your docs. Use `examples` to link to visual material on your site.

## Writing and updating entries

1. Look for the project's URL and any previous location first. Update an
   existing listing in place. When a project moves, explain the change in
   the pull request. Two independent projects can use the same title.
2. Use the publisher's preferred HTTPS page, including the full path. Pick
   the page where a reader can learn how to use the project. Avoid release
   archives, tracking links and placeholder entries for future projects.
3. Pick the main reason someone would visit.

   | Kind | What readers will find |
   | --- | --- |
   | `platform` | A platform on which to build an application |
   | `package` | Reusable Roc code to import |
   | `resource` | A guide, reference, development tool or starter template |
   | `showcase` | An application or example project to explore |

   Use the `tools` or `templates` tag where appropriate. The site reserves
   the Official badge for project URLs under `https://github.com/roc-lang/`.

4. Describe what someone can do in one sentence. Mention a required platform
   if the publisher specifies one. Prefer concrete terms such as “Parse CSV
   files into records” over claims like “The best parser for Roc”.
5. If an existing topic needs another spelling, add an alias in
   [Topics.roc](../site/Topics.roc). For a new filter, add its tag to the
   most relevant group there. Explain which projects should qualify in the PR.
   An ungrouped tag appears under **Other topics**. See the
   [topic design notes](index-research.md#topics-and-search-terms).
6. Include optional links only when they give readers a useful next step.
   Omit missing fields. Keep links in the dedicated fields. The description
   renderer supports paragraphs, headings, emphasis, inline code and fenced
   code blocks. It omits raw HTML, images, tables and lists.

Read the draft once for accuracy and once for wording. Check each link,
API name and example against the material the publisher supplies. Cut
repeated claims and adjectives that tell the reader how to feel.
See the [Human Writing guide](https://gist.github.com/lukewilliamboswell/d233264c1285f907d3442e5a923a9888)
for examples.

## Optional prompt for an AI assistant

> Draft one YAML entry or a minimal edit using this guide, the existing
> catalogue and the project information I provide. Keep the publisher's full
> URL and path. Look for an existing entry before adding one. If the project
> only supports the old Rust compiler, leave it out. Ask me about missing
> required facts or unclear scope. Omit unsupported optional details. Reuse
> relevant tags and write a short, factual summary. Reserve keywords for
> useful search terms missing from the summary, tags, title and URL.
> Include the app header and named release URL placeholders in app examples.
> Include a description
> that explains the problem, a concrete use case and relevant constraints
> for a reader new to the project. Use only the material I supply.
> Do not fetch packages, run builds, invent links or infer compatibility.
> Show the proposed change for my review.
