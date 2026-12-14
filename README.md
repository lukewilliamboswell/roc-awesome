
# Roc Awesome

Platforms, packages, resources and showcases for the Roc programming language.

To add or update a project, edit [index.yaml](index.yaml) using the
[entry guide](docs/entry-template.md). Each pull request builds the
searchable directory and [Markdown index](docs/llms.md) from that file.
You can [run the directory locally](docs/running.md) to preview your changes.

The lists below are a snapshot of the original collection. New entries
belong in the YAML file only.

This repository uses the [Universal Permissive License 1.0](LICENSE).
Listed projects have their own licences.

- **Repository** [roc-lang/roc](https://github.com/roc-lang/roc)
- **Language Reference** [docs/langref](https://github.com/roc-lang/roc/tree/main/docs/langref)
- **Exercism Track** [exercism.org/tracks/roc](https://exercism.org/tracks/roc)

> Note: I highly recommend you checkout [roc-star](https://lukewilliamboswell.github.io/roc-star/) for Roc correctness and performance tooling.

## Roc Packages

- [grayrest/roc-regex](https://github.com/grayrest/roc-regex): Regular expressions
- [hasnep/roc-ascii](https://github.com/hasnep/roc-ascii): ASCII string and character types
- [imclerran/roc-isodate](https://github.com/imclerran/roc-isodate): Date, time, and duration types with ISO 8601 parsing and formatting
- [jaredramirez/roc-redis](https://github.com/jaredramirez/roc-redis): A binary-safe, platform-agnostic Redis client for Roc
- [jaredramirez/roc-uuid](https://github.com/jaredramirez/roc-uuid): RFC 9562 UUIDs with parsing, versions 3, 4, 5, 7 and 8, and version 7 IDs that stay in order, on any platform
- [jwoudenberg/roc-gregorian](https://cdn.jasperwoudenberg.com/gregorian.html): Working with dates and times
- [jwoudenberg/roc-rvn](https://cdn.jasperwoudenberg.com/rvn.html): A Roc-like serialization format
- [Karakatiza666/roc-apache-arrow](https://github.com/Karakatiza666/roc-apache-arrow): Apache Arrow columnar format: zero-copy access to host arrays through the C Data Interface, and an IPC stream reader
- [Karakatiza666/roc-app-header](https://github.com/Karakatiza666/roc-app-header): Read and edit Roc app, package and platform headers, parse package release URLs, and select versions (MVS)
- [Karakatiza666/roc-base58](https://github.com/Karakatiza666/roc-base58): Base58 encoding and decoding with the Bitcoin alphabet
- [Karakatiza666/roc-cbor](https://github.com/Karakatiza666/roc-cbor): CBOR encoding and decoding with derived readers and writers
- [Karakatiza666/roc-jwt](https://github.com/Karakatiza666/roc-jwt): Decode JSON Web Tokens, check `alg` and claims, and select keys from a JWK Set (bring your own crypto)
- [Karakatiza666/roc-mcp-sdk](https://github.com/Karakatiza666/roc-mcp-sdk): Write Model Context Protocol (MCP) servers: tools, resources, prompts and requests to the client, over stdio on any platform
- [Karakatiza666/roc-semver](https://github.com/Karakatiza666/roc-semver): Semantic Versioning 2.0.0 versions and npm/Cargo-style version ranges
- [Karakatiza666/roc-s2-geometry](https://github.com/Karakatiza666/roc-s2-geometry): Port of Google's S2 Geometry Library: spherical geometry and hierarchical cell IDs for spatial indexing
- [Karakatiza666/roc-tar](https://github.com/Karakatiza666/roc-tar): Streaming tar archive reader (ustar, pax, GNU long names)
- [Karakatiza666/roc-toml](https://github.com/Karakatiza666/roc-toml): TOML 1.0 parsing and printing, with edits that keep comments and formatting
- [Karakatiza666/roc-websocket](https://github.com/Karakatiza666/roc-websocket): Platform-independent WebSocket (RFC 6455) to use in packages and apps: protocol core, client and server that platform adapters implement
- [kili-ilo/roc-random](https://github.com/kili-ilo/roc-random): Random number generation
- [lukewilliamboswell/plume](https://github.com/lukewilliamboswell/plume): Interactive charts (bar, line, scatter, pie, Sankey) built from typed traces and layouts, rendered with Plotly.js
- [lukewilliamboswell/roc-ansi](https://github.com/lukewilliamboswell/roc-ansi): ANSI escape codes for color, styling & cursor control
- [lukewilliamboswell/roc-docx](https://github.com/lukewilliamboswell/roc-docx): Read and write Word documents (.docx) in pure Roc
- [lukewilliamboswell/roc-font](https://github.com/lukewilliamboswell/roc-font): Read TrueType/OpenType fonts and shape text into positioned glyphs, in pure Roc
- [lukewilliamboswell/roc-graph-layout](https://github.com/lukewilliamboswell/roc-graph-layout): Graph layout algorithms, plus a package for parsing and rendering Mermaid diagrams
- [lukewilliamboswell/roc-parser](https://github.com/lukewilliamboswell/roc-parser): Parser combinators plus ready-made parsers for CSV, JSON, YAML, XML, Markdown, AsciiDoc, HTTP, and Roc source
- [lukewilliamboswell/roc-pandoc](https://github.com/lukewilliamboswell/roc-pandoc): Build Pandoc documents with a type-safe interface
- [lukewilliamboswell/roc-pdf](https://github.com/lukewilliamboswell/roc-pdf): PDF generation
- [lukewilliamboswell/roc-time](https://github.com/lukewilliamboswell/roc-time): Dates, times, and durations
- [lukewilliamboswell/weaver](https://github.com/lukewilliamboswell/weaver): Ergonomic command-line argument parser
- [mpizenberg/rocsat](https://github.com/mpizenberg/rocsat): SAT solver
- [niclas-ahden/joy-html](https://github.com/niclas-ahden/joy-html): HTML for [Joy](https://github.com/niclas-ahden/joy) apps
- [niclas-ahden/roc-base64](https://github.com/niclas-ahden/roc-base64): Base64 encoding and decoding
- [niclas-ahden/roc-crc32](https://github.com/niclas-ahden/roc-crc32): CRC32 checksum calculation
- [niclas-ahden/roc-database-url](https://github.com/niclas-ahden/roc-database-url): `DATABASE_URL` parsing
- [niclas-ahden/roc-deflate](https://github.com/niclas-ahden/roc-deflate): DEFLATE compression
- [niclas-ahden/roc-hmac](https://github.com/niclas-ahden/roc-hmac): HMAC in pure Roc
- [niclas-ahden/roc-human-readable-file-size](https://github.com/niclas-ahden/roc-human-readable-file-size): Format your file sizes
- [niclas-ahden/roc-maybe](https://github.com/niclas-ahden/roc-maybe): Ergonomic optional values ([note before using](https://roc-lang.org/faq#option-type))
- [niclas-ahden/roc-md5](https://github.com/niclas-ahden/roc-md5): MD5 in pure Roc
- [niclas-ahden/roc-non-zero](https://github.com/niclas-ahden/roc-non-zero): Non-zero number type
- [niclas-ahden/roc-openapi](https://github.com/niclas-ahden/roc-openapi): Validate HTTP request bodies against OpenAPI 3.x specs
- [niclas-ahden/roc-pg](https://github.com/niclas-ahden/roc-pg): PostgreSQL client with compile-time checked SQL
- [niclas-ahden/roc-playwright](https://github.com/niclas-ahden/roc-playwright): Browser automation in Roc using Playwright
- [niclas-ahden/roc-prng](https://github.com/niclas-ahden/roc-prng): Pseudo-random number generation
- [niclas-ahden/roc-scram](https://github.com/niclas-ahden/roc-scram): SCRAM in pure Roc
- [niclas-ahden/roc-sendgrid](https://github.com/niclas-ahden/roc-sendgrid): Send emails using SendGrid in Roc
- [niclas-ahden/roc-spec](https://github.com/niclas-ahden/roc-spec): Parallel tests with isolated test environments
- [niclas-ahden/roc-url](https://github.com/niclas-ahden/roc-url): URL parsing and construction
- [niclas-ahden/roc-vcr](https://github.com/niclas-ahden/roc-vcr): Record and replay HTTP interactions in your test suite
- [niclas-ahden/roc-xlsx](https://github.com/niclas-ahden/roc-xlsx): XLSX spreadsheets
- [niclas-ahden/roc-xml](https://github.com/niclas-ahden/roc-xml): Simple XML generation
- [niclas-ahden/roc-zip](https://github.com/niclas-ahden/roc-zip): Create and extract basic ZIP archives in Roc
- [obust/terrocotta](https://github.com/obust/terrocotta): GUI library with a Clay-style layout engine and MVU architecture, rendering via roc-ray
- [roc-lang/http](https://github.com/roc-lang/http): HTTP request and response types for use across platforms
- [roc-lang/path](https://github.com/roc-lang/path): OS filesystem path manipulation
- [roc-lang/unicode](https://github.com/roc-lang/unicode): Unicode text processing (grapheme clusters, code points)

## Roc Platforms

- [D35P4C1T0/rocboy](https://github.com/D35P4C1T0/rocboy): Game Boy and Game Boy Color emulator with a custom Roc platform for x86-64 Linux
- [grayrest/roc-tower-platform](https://github.com/grayrest/roc-tower-platform): Build HTTP servers with pure handlers and SQLite. Requires the author’s compiler patches
- [GW-Jack/concave](https://github.com/GW-Jack/concave): A Convex-style Roc platform for building reactive, scale-to-zero web applications
- [lukewilliamboswell/basic-ssg](https://lukewilliamboswell.github.io/basic-ssg/): Static Site Generation
- [lukewilliamboswell/roc-star](https://github.com/lukewilliamboswell/roc-star): Correctness and Performance tooling for pure Roc code
- [lukewilliamboswell/roc-gui](https://github.com/lukewilliamboswell/roc-gui): Experimental cross-platform GUI using GPUI
- [lukewilliamboswell/roc-native-android](https://github.com/lukewilliamboswell/roc-native-android): Native Android apps
- [lukewilliamboswell/roc-native-macos](https://github.com/lukewilliamboswell/roc-native-macos): Native macOS applications
- [lukewilliamboswell/roc-native-windows](https://github.com/lukewilliamboswell/roc-native-windows): Native Windows applications
- [lukewilliamboswell/roc-platform-template-go](https://github.com/lukewilliamboswell/roc-platform-template-go): Go platform template
- [lukewilliamboswell/roc-platform-template-rust](https://github.com/lukewilliamboswell/roc-platform-template-rust): Rust platform template
- [lukewilliamboswell/roc-platform-template-zig](https://github.com/lukewilliamboswell/roc-platform-template-zig): Zig platform template
- [lukewilliamboswell/roc-ray](https://github.com/lukewilliamboswell/roc-ray): Cross-platform graphics using Raylib
- [lukewilliamboswell/roc-signals](https://github.com/lukewilliamboswell/roc-signals): Experimental Roc platform for the Web
- [lukewilliamboswell/roc-wasm4](https://github.com/lukewilliamboswell/roc-wasm4): WASM-4 Games
- [niclas-ahden/joy](https://github.com/niclas-ahden/joy): Full-stack web framework for building isomorphic web apps in Roc
- [removewingman/restricted-roc](https://codeberg.org/removewingman/restricted-roc): CLI apps that can sandbox themselves, restricting syscall and filesystem access
- [Karakatiza666/roc-cloudflare-workers](https://github.com/Karakatiza666/roc-cloudflare-workers): Build Cloudflare Workers apps that handle many concurrent requests per isolate, with most Workers APIs available
- [roc-lang/basic-cli](https://github.com/roc-lang/basic-cli): CLI apps
- [roc-lang/basic-webserver](https://github.com/roc-lang/basic-webserver): Webservers

### Host Glue Scripts

Glue scripts generate the host-side bindings for a platform in a given language. The scripts maintained in the Roc repo are just a starting point. You are encouraged to innovate, and to write and share glue scripts for other languages and use cases!

- [Pixelsprout/roc-odin-glue](https://github.com/Pixelsprout/roc-odin-glue): Glue script for hosts written in Odin
- [roc-lang/roc](https://github.com/roc-lang/roc/tree/main/src/glue/src): Glue scripts maintained alongside the compiler, a starting point for writing your own

## Tools
- [ageron/roclet](https://ageron.github.io/roclet/): Reactive notebooks in Roc that run in your browser, as Roc apps, or export to Markdown
- [faldor20/tree-sitter-roc](https://github.com/faldor20/tree-sitter-roc): Tree-sitter grammar (updated for the new syntax) — also powers Helix & Neovim
- [grayrest/roc-just](https://github.com/grayrest/roc-just): A Roc port of the just task runner
- [h2000/zed-roc](https://github.com/h2000/zed-roc): Zed editor support, using the new grammar & LSP
- [hasnep/pre-commit-roc](https://github.com/hasnep/pre-commit-roc): Pre-commit hooks for the Roc language
- [lukewilliamboswell/embed-roc-in-dotnet](https://github.com/lukewilliamboswell/embed-roc-in-dotnet): Example of embedding Roc in a .NET application
- [lukewilliamboswell/roc-blueprint](https://github.com/lukewilliamboswell/roc-blueprint): Declare dev environments, tasks, builds and workflows in a typed `Blueprint.roc`, with pinned downloads or Nix tools shared by contributors and CI
- [Karakatiza666/roc-cloudflare-workers-cli](https://github.com/Karakatiza666/roc-cloudflare-workers-cli): Companion CLI for the Cloudflare Workers platform: project setup and Wrangler config checks
- [Karakatiza666/roc-reify-nightlies](https://github.com/Karakatiza666/roc-reify-nightlies): Nightly releases of a Roc compiler fork with reflection support
- [Karakatiza666/roc-syntax-mcp](https://www.npmjs.com/package/roc-syntax-mcp): MCP server that teaches coding agents Roc, platforms and packages, checks the code and provides Hoogle-style function search
- [roc-lang/release-package](https://github.com/roc-lang/release-package): GitHub Actions for publishing Roc packages and platforms
- [roc-lang/roc-overlay](https://github.com/roc-lang/roc-overlay): A Nix flake to easily install Roc new-compiler nightlies
- [roc-lang/roc-vscode](https://github.com/roc-lang/roc-vscode): VSCode plugin
- [roc-lang/setup-roc](https://github.com/roc-lang/setup-roc): Install Roc in GitHub Actions on Linux, macOS and Windows

## Roc Applications / Showcases

- [lukewilliamboswell/aoc](https://github.com/lukewilliamboswell/aoc): Advent of Code puzzle solutions 🎄
- [thebrandonlucas/kai](https://github.com/thebrandonlucas/kai): A friendly CLI frontend for Nix and reproducible systems
- [roc.lynrummy.com](https://roc.lynrummy.com/): Steve Howell's portfolio of Roc apps, written with Claude, ranges from animated shorts and browser games to a BASIC interpreter, an online book that teaches Roc through a real program, and a live chat server built on his roc-markdown and roc-syntax-color packages. The write-ups show where Roc's types and pure functions carried the design, and how Roc works alongside Zig, WebAssembly and JavaScript.
- [hassox/termigan](https://github.com/hassox/termigan): Standalone browser terminal viewer with a pure Roc WebAssembly VT core (zero imports), Canvas 2D renderer, mirror/fit scaling, and HTML Popover expansion
