app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import cli.OsStr
import cli.Path
import cli.Stdout
import cli.Url
import Catalog

## Resolve local links as a GitHub Pages project. No publisher requests.
base : Url
base = "https://example.org/roc-awesome/"

resolve : Str, Str -> Try(Str, _)
resolve = |parent, target| {
	url = base.resolve(parent)?.resolve(target)?
	if !url.to_str().starts_with(base.to_str()) {
		return Err(OutsideProject({ parent, target }))
	}
	path = url.path().drop_prefix(base.path())
	Ok(if (path.is_empty()) "index.html" else path)
}

read! : Str => Try(Str, _)
read! = |path| {
	body = Path.read_utf8!(Path.utf8("dist/${path}"))?
	if path.starts_with("${Catalog.object_root}/") {
		hash = Crypto.SHA256.hash(body.to_utf8()).to_hex()
		if path != Catalog.object_path(hash) and path != "${Catalog.object_root}/${hash}.md" {
			return Err(WrongDigest(path))
		}
	}
	Ok(body)
}

## Only the recurring link forms emitted by our HTML, CSS and Markdown writers.
links : Str, Str, Str -> List(Str)
links = |body, prefix, suffix| body.split_on(prefix).drop_first(1).map(|chunk| chunk.split_on(suffix).first() ?? "")

check_html! : Str, Set(Str) => Try(Set(Str), _)
check_html! = |path, seen| {
	var $styles = seen
	html = read!(path)?
	prefixes = if (path == "index.html") ["href=\"", "src=\"", "from \"", "wasmUrl: \""] else ["href=\"", "src=\""]
	for prefix in prefixes {
		for target in links(html, prefix, "\"") {
			if !target.starts_with("https://") {
				file = resolve(path, target)?
				if file.ends_with(".css") and !$styles.contains(file) {
					$styles = $styles.insert(file)
					for asset in links(read!(file)?, "url(\"", "\"") {
						if !asset.starts_with("data:") {
							check_file!(resolve(file, asset)?)?
						}
					}
				} else {
					check_file!(file)?
				}
			}
		}
	}
	Ok($styles)
}

check_file! : Str => Try({}, _)
check_file! = |path| {
	if !(Path.is_file!(Path.utf8("dist/${path}"))?) {
		return Err(MissingFile(path))
	}
	Ok({})
}

check_scope! : Catalog.Scope, Dict(Str, U64) => Try(List(Catalog.Project), _)
check_scope! = |scope, counts| {
	path = Catalog.manifest_path(scope)
	parsed : Try(Catalog.Manifest, [InvalidJson(Str)])
	parsed = Json.parse(read!(path)?)
	manifest = parsed?
	var $rows = if (manifest.cards.is_empty()) manifest.projects else []
	for hash in manifest.cards {
		block : Try(List(Catalog.Project), [InvalidJson(Str)])
		block = Json.parse(read!(Catalog.object_path(hash))?)
		$rows = $rows.concat(block?)
	}
	rows = $rows
	if rows != rows.keep_if(Catalog.is_official).concat(rows.drop_if(Catalog.is_official)) {
		return Err(WrongPublisherOrder(path))
	}
	if manifest.counts != counts or counts.get(Catalog.category(scope).slug) != Ok(rows.len()) or rows.take_first(Catalog.page_size) != manifest.projects {
		return Err(WrongManifest(path))
	}
	var $keys = []
	for hash in manifest.keys {
		$keys = $keys.concat(read!(Catalog.object_path(hash))?.split_on("\n"))
	}
	if rows.len() > Catalog.page_size and $keys != rows.map(Catalog.search_line) {
		return Err(WrongSearchText(path))
	}
	topics = if manifest.topic_file.is_empty() {
		manifest.topics
	} else {
		decoded : Try(List(Str), [InvalidJson(Str)])
		decoded = Json.parse(read!(Catalog.object_path(manifest.topic_file))?)
		decoded?
	}
	var $tags = Set.empty()
	for row in rows {
		for tag in row.tags {
			$tags = $tags.insert(tag)
		}
	}
	if Set.from_list(topics) != $tags or topics.len() != $tags.len() {
		return Err(WrongTopics(path))
	}
	Ok(rows)
}

check_markdown! : List(Catalog.Project), Set(Str) => Try({}, _)
check_markdown! = |projects, seen| {
	var $styles = seen
	var $remaining = Dict.empty()
	for project in projects {
		$remaining = $remaining.insert(project.path.replace_first(".html", ".md"), project)
	}
	if $remaining.len() != projects.len() {
		return Err(DuplicateProject)
	}
	for target in links(read!("llms.txt")?, "](", ")") {
		group = resolve("llms.txt", target)?
		body = read!(group)?
		if group != "p/contribute.md" {
			for detail in links(body, "](", ")") {
				path = resolve(group, detail)?
				project = $remaining.get(path) ? |_| UnknownOrRepeatedProject(path)
				if !read!(path)?.contains("<${project.url}>") {
					return Err(WrongPublisher(path))
				}
				if !project.details.is_empty() {
					fragment = read!(Catalog.object_path(project.details))?
					if fragment.is_empty() or !read!(project.path)?.contains(fragment) {
						return Err(WrongCardDetails(project.path))
					}
				}
				$styles = check_html!(project.path, $styles)?
				$remaining = $remaining.remove(path)
			}
		}
	}
	if !$remaining.is_empty() {
		return Err(MissingProjects($remaining.keys()))
	}
	Ok({})
}

main! : List(OsStr) => Try({}, _)
main! = |_args| {
	if read!("license.txt")? != Path.read_utf8!("../LICENSE")? {
		return Err(WrongLicense)
	}
	index_styles = check_html!("index.html", Set.empty())?
	styles = check_html!("p/contribute.html", index_styles)?
	parsed : Try(Catalog.Manifest, [InvalidJson(Str)])
	parsed = Json.parse(read!(Catalog.manifest_path(All))?)
	counts = parsed?.counts
	projects = check_scope!(All, counts)?
	for scope in Catalog.scopes {
		match scope {
			All => {}
			Only(kind) => {
				if check_scope!(scope, counts)? != projects.keep_if(|row| row.kind == kind) {
					return Err(WrongCategory(kind))
				}
			}
		}
	}
	check_markdown!(projects, styles)?
	Stdout.line!("Checked ${projects.len().to_str()} projects under ${base.path()}")
}
