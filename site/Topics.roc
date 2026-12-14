## Preferred browse labels, grouped for the topic picker. A new term still
## appears under Other topics until someone gives it a home.
Topics :: [].{
	Group : { heading : Str, tags : List(Str) }

	groups : List(Group)
	groups = [
		{ heading: "Web and networking", tags: "web browser servers serverless static-sites http websocket urls html network email".split_on(" ") },
		{ heading: "Apps and interfaces", tags: "ui desktop cli terminal signals reactive games audio graphics layout fonts".split_on(" ") },
		{ heading: "Data and formats", tags: "parsing serialization encoding binary text csv json yaml markdown streaming configuration".split_on(" ") },
		{ heading: "Storage and files", tags: "database postgres sqlite sql filesystem archives compression documents spreadsheets".split_on(" ") },
		{ heading: "Building and publishing", tags: "automation build ci github-actions deployment publishing dependencies versions nix templates".split_on(" ") },
		{ heading: "Language and tooling", tags: "compiler bindings code-generation types tools editors lsp tree-sitter mcp".split_on(" ") },
		{ heading: "Platforms and systems", tags: "platforms android wasm linux macos windows processes".split_on(" ") },
		{ heading: "Testing and reliability", tags: "testing integration-testing validation performance authentication hashing checksums".split_on(" ") },
		{ heading: "Math and time", tags: "math random simulation geometry logic date-time scheduling".split_on(" ") },
		{ heading: "Text and presentation", tags: "regex formatting identifiers visualization search".split_on(" ") },
		{ heading: "Learning and reference", tags: "learning exercises reference".split_on(" ") },
	]

	sections : List(Str) -> List(Group)
	sections = |items| {
		var $remaining = items
		var $visible = []
		for group in groups {
			tags = $remaining.keep_if(|tag| group.tags.contains(tag))
			if !tags.is_empty() {
				$visible = $visible.append({ ..group, tags })
				$remaining = $remaining.drop_if(|tag| group.tags.contains(tag))
			}
		}
		if ($remaining.is_empty()) $visible else $visible.append({ heading: "Other topics", tags: $remaining })
	}

	## Search common spellings without adding extra buttons for one concept.
	aliases : Str -> Str
	aliases = |tag| match tag {
		"ci" => "continuous integration"
		"cli" => "command line command-line"
		"csv" => "comma separated values"
		"database" => "databases"
		"date-time" => "dates time calendar datetime"
		"filesystem" => "file system files"
		"lsp" => "language server protocol"
		"mcp" => "model context protocol"
		"network" => "networking"
		"parsing" => "parser parsers"
		"postgres" => "postgresql"
		"regex" => "regular expressions regexp"
		"serialization" => "serialisation"
		"ui" => "user interface"
		"urls" => "url uri"
		"visualization" => "visualisation"
		"wasm" => "webassembly"
		"websocket" => "websockets"
		_ => ""
	}

	matches : Str, Str -> Bool
	matches = |tag, term| tag.contains(term) or tag.replace_each("-", " ").contains(term) or aliases(tag).contains(term)
}

## A topic has one home in the picker.
expect {
	tags = Topics.groups.fold([], |all, group| all.concat(group.tags))
	Set.from_list(tags).len() == tags.len()
}

## Omit empty sections and preserve uncategorized topics.
expect Topics.sections(["cli", "new-topic"]) == [
	{ heading: "Apps and interfaces", tags: ["cli"] },
	{ heading: "Other topics", tags: ["new-topic"] },
]
