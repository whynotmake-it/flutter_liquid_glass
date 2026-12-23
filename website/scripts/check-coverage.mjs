// node scripts/check-coverage.mjs [--all]
// Fails when the source file of a public name belongs to no page of
// src/nav.mjs, or when a page of nav.mjs has no content. It warns of entries of
// nav.mjs with no public name behind them, of files two pages claim, and of
// pages that own names and have no <ApiIndex />. --all also lists the pages
// that are complete.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

process.chdir(fileURLToPath(new URL('..', import.meta.url)));
const { api } = await import('../src/lib/data.mjs');
const { guidePages } = await import('../src/nav.mjs');
const { entryOf, ownerEntries, pageOf } = await import('../src/components/api/owners.mjs');

const symbols = Object.values(api().symbols);
if (symbols.length === 0) {
  console.error('src/generated/api.json is missing or empty: run `npm run api` first.');
  process.exit(1);
}

const files = new Map();
for (const symbol of symbols) {
  const names = files.get(symbol.source.path) ?? [];
  names.push(symbol.name);
  files.set(symbol.source.path, names);
}

const owned = new Map(guidePages.map((page) => [page.slug, []]));
const orphans = [];
for (const [file, names] of files) {
  const page = pageOf(file);
  if (page) owned.get(page.slug).push(...names);
  else orphans.push([file, names]);
}

const contentOf = (slug) =>
  ['.mdx', '.md', '/index.mdx', '/index.md']
    .map((end) => `src/content/docs/${slug}${end}`)
    .concat([`src/pages/${slug}.astro`, `src/pages/${slug}/index.astro`])
    .find((file) => fs.existsSync(file));

const rows = guidePages.map((page) => {
  const file = contentOf(page.slug);
  const names = owned.get(page.slug);
  const text = file ? fs.readFileSync(file, 'utf8') : '';
  const indexed = /<ApiIndex\b/.test(text);
  return {
    slug: page.slug,
    file,
    names: names.length,
    missing: !file,
    unlisted: Boolean(file) && names.length > 0 && !indexed,
  };
});

const used = new Set([...files.keys()].map(entryOf));
const stale = ownerEntries.filter((entry) => !used.has(entry));
const twice = ownerEntries.filter(({ path: owner }, index) => ownerEntries.findIndex((other) => other.path === owner) < index);

const all = process.argv.includes('--all');
const width = Math.max(...rows.map((row) => row.slug.length));
console.log(`${'Page'.padEnd(width)}  Names  State`);
for (const row of rows) {
  const state = row.missing ? 'no content' : row.unlisted ? 'no <ApiIndex />' : 'ok';
  if (state === 'ok' && !all) continue;
  console.log(`${row.slug.padEnd(width)}  ${String(row.names).padStart(5)}  ${state}`);
}
const missing = rows.filter((row) => row.missing);
const unlisted = rows.filter((row) => row.unlisted);
const covered = symbols.length - orphans.reduce((sum, [, names]) => sum + names.length, 0);
console.log(`\n${rows.length - missing.length} of ${rows.length} pages written; ${covered} of ${symbols.length} public names belong to a page.`);

const report = (title, lines) => {
  if (lines.length === 0) return;
  console.error(`\n${title}`);
  for (const line of lines) console.error(`  ${line}`);
};
report('Public names of files that no page of nav.mjs explains:', orphans.map(([file, names]) => `${file}: ${names.join(', ')}`));
report('Warning: entries of nav.mjs with no public name behind them:', stale.map(({ entry, page }) => `${entry} (${page.slug})`));
report('Warning: files two pages of nav.mjs claim:', twice.map(({ entry, page }) => `${entry} (${page.slug})`));
report('Pages of nav.mjs without content:', missing.map((row) => path.join('src/content/docs', `${row.slug}.mdx`)));
report('Warning: pages that own names and have no <ApiIndex />:', unlisted.map((row) => row.file));

process.exit(orphans.length + missing.length > 0 ? 1 : 0);
