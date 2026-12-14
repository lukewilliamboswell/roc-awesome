// Check local build output as a GitHub Pages project. Never request publisher URLs.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';

const dist = new URL('../site/dist/', import.meta.url);
const base = new URL('https://example.org/roc-awesome/');
function read(path, parent = base) {
  const url = new URL(path, parent);
  assert.ok(url.href.startsWith(base.href), `${path} escapes the project path`);
  const file = new URL(url.pathname.slice(base.pathname.length) || 'index.html', dist);
  const bytes = readFileSync(file);
  if (url.pathname.includes('/data/objects/')) {
    const hash = createHash('sha256').update(bytes).digest('hex');
    assert.ok(url.pathname.endsWith('/' + hash + '.txt') || url.pathname.endsWith('/' + hash + '.md'),
      `Wrong digest for ${url.pathname}`);
  }
  return bytes.toString('utf8');
}

const stylesheets = new Set();
function checkHtml(path) {
  const html = read(path);
  for (const [, target] of html.matchAll(/(?:href|src)="([^"]+)"/g)) {
    if (target.startsWith('https://')) continue;
    const url = new URL(target, new URL(path, base));
    if (target.endsWith('.css')) {
      if (stylesheets.has(url.href)) continue;
      stylesheets.add(url.href);
      // The app and detail pages load the same CSS from different directories.
      for (const [, asset] of read(url.href).matchAll(/url\("([^"]+)"\)/g)) {
        if (!asset.startsWith('data:')) read(asset, url);
      }
    } else read(url.href);
  }
}

checkHtml('index.html');
checkHtml('p/contribute.html');
const all = JSON.parse(read('data/all.json'));
const projects = new Map();
for (const [kind, count] of Object.entries(all.counts)) {
  const manifest = JSON.parse(read(`data/${kind}.json`));
  const block = hash => read(`data/objects/${hash}.txt`);
  const rows = manifest.cards.length
    ? manifest.cards.flatMap(hash => JSON.parse(block(hash)))
    : manifest.projects;
  assert.equal(rows.length, count);
  assert.deepEqual(rows.slice(0, manifest.projects.length), manifest.projects);
  if (manifest.keys.length) {
    assert.equal(manifest.keys.flatMap(hash => block(hash).split('\n')).length, count);
  }
  const topics = manifest.topic_file ? JSON.parse(block(manifest.topic_file)) : manifest.topics;
  assert.deepEqual(new Set(topics), new Set(rows.flatMap(row => row.tags)));
  for (const row of rows) {
    if (kind === 'all') projects.set(row.path.replace(/\.html$/, '.md'), row.url);
    else assert.equal(row.kind.toLowerCase(), kind);
  }
}

assert.equal(projects.size, all.counts.all);
const groups = read('llms.txt').matchAll(/\]\((data\/objects\/[a-f0-9]+\.md)\)/g);
for (const [, group] of groups) {
  for (const [, target] of read(group).matchAll(/\]\((\.\.\/\.\.\/p\/\d+\.md)\)/g)) {
    const parent = new URL(group, base);
    const path = new URL(target, parent).pathname.slice(base.pathname.length);
    assert.ok(projects.has(path), `Unknown or repeated project ${path}`);
    assert.ok(read(target, parent).includes(`<${projects.get(path)}>`));
    checkHtml(path.replace(/\.md$/, '.html'));
    projects.delete(path);
  }
}
assert.equal(projects.size, 0, 'Some projects are missing from the Markdown index');
console.log(`Checked ${all.counts.all} projects under ${base.pathname}`);
