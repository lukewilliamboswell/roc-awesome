# Draft an entry for Roc Awesome

Use this template for a project or resource that helps people using the
current Roc compiler. Edit `index.yaml` in the root of the Roc Awesome
repository and open a pull request. A new release alone needs no edit.
The publisher maintains release and compatibility information.

## Copy this block

Each entry in `index.yaml` starts with a dash. Replace the sample
values with the project's own information. The first four fields are required.
Choose one kind from `package`, `platform`, `tool`, `template`, `showcase` or
`resource`. Keep the full URL, even when the title is unique.

```yaml
- url: "https://github.com/lukewilliamboswell/roc-signals"
  kind: "platform"
  summary: "Build interactive browser apps in Roc and WebAssembly."
  tags: ["web", "ui", "wasm"]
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
  tags: ["dates", "time"]

- url: "https://exercism.org/tracks/roc"
  kind: "resource"
  summary: "Practice Roc with programming exercises."
  tags: ["learning", "exercises"]
```

## Optional description

Give a reader a detail that helps them decide whether to try the project.
For example, the roc-xlsx entry explains that cells hold text, so a postcode
like `0800` keeps its leading zero. Skip the description when the summary
already covers what you know.
You can include inline code and fenced code blocks. Mark Roc examples with
`roc` for syntax highlighting. This fictional chart package illustrates
how to show a small input alongside the explanation.

````yaml
- url: "https://example.org/alice/roc-charts"
  kind: "package"
  summary: "Plot time series as SVG charts."
  tags: ["charts", "svg"]
  description: |-
    Use this package to add charts to a static report. Pass a list of
    observations and save the resulting SVG alongside the report.

    A missing reading leaves a gap in the line. In this example the sensor
    went offline at noon, then recorded a real zero at 2 pm.

    ```roc
    readings = [
        { hour: 11, value: Reading(3) },
        { hour: 12, value: Missing },
        { hour: 13, value: Missing },
        { hour: 14, value: Reading(0) },
    ]
    ```
  examples: "https://example.org/alice/roc-charts/examples"
````

Keep the summary useful on its own. The description appears on the detail
page and has no effect on search order. Leave installation steps and full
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
   | `package` | Reusable Roc code to import |
   | `platform` | A platform on which to build an application |
   | `tool` | Development tooling, editor support or a workflow |
   | `template` | A starting point to copy or adapt |
   | `showcase` | An application or example project to explore |
   | `resource` | A guide, reference, article or learning resource |

4. Describe what someone can do in one sentence. Mention a required platform
   if the publisher specifies one. Prefer concrete terms such as “Parse CSV
   files into records” over claims like “The best parser for Roc”.
5. Reuse relevant tags from similar entries. Aim for two or three lowercase
   topics. Skip generic tags like `roc`, unrelated search terms and lists of
   every exported module.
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
> relevant tags and write a short, factual summary. Include a description
> only when I supply the material. Do not fetch packages, run builds, invent
> links or infer compatibility. Show the proposed change for my review.
