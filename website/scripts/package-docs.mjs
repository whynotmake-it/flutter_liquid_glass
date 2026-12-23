// npm run package-docs [-- --check]
// Writes the pages of src/nav.mjs as Markdown into packages/apple_liquid_glass/doc/,
// where `dart run apple_liquid_glass:docs` reads them. It reads the API from the
// packages' sources itself. --check writes nothing and fails when a file there is
// not what the code and pages give.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

process.chdir(fileURLToPath(new URL('..', import.meta.url)));
process.env.DOCS_BASE = '/flutter_liquid_glass';

const { pageMarkdown } = await import('../src/lib/markdown.mjs');
const { site, href } = await import('../src/site.mjs');
const { topics } = await import('../src/nav.mjs');
const { searchWords } = await import('../src/search-words.mjs');
const { symbolsOfPage } = await import('../src/components/api/model.mjs');

const home = '../packages/apple_liquid_glass/';
const root = `${home}doc/`;
const check = process.argv.includes('--check');

const slugs = new Set(topics.flatMap((topic) => topic.groups.flatMap((group) => group.pages.map((page) => page.slug))));

/** Names stand without their links and pages are written as the tool takes them. */
const links = {
  api: (_, text) => text,
  page: (target, text) => {
    if (target.startsWith('/api/')) return text;
    const page = /^\/([\w/-]+?)\/?(#.*)?$/.exec(target);
    return page && slugs.has(page[1]) ? `[${text}](${page[1]}${page[2] ?? ''})` : `[${text}](${new URL(href(target), site.url).href})`;
  },
  source: (file, line, text) => {
    if (!file.startsWith('packages/') && text !== file) return text;
    const own = home.slice('../'.length);
    const place = `${file.startsWith(own) ? file.slice(own.length) : file}${line ? `:${line}` : ''}`;
    return text === file ? `\`${place}\`` : `${text} (\`${place}\`)`;
  },
};

const files = new Map();

const contentOf = (slug) =>
  ['.mdx', '.md', '/index.mdx', '/index.md']
    .map((end) => `src/content/docs/${slug}${end}`)
    .find((file) => fs.existsSync(file));

function entryOf(slug, file) {
  const [, head, body] = /^---\n([\s\S]*?)\n---\n([\s\S]*)$/.exec(fs.readFileSync(file, 'utf8'));
  const data = {};
  for (const line of head.split('\n')) {
    const [, key, value] = /^(\w+):\s*(.*)$/.exec(line) ?? [];
    if (key) data[key] = value.replace(/^(['"])([\s\S]*)\1$/, '$2').replaceAll("''", "'");
  }
  return { id: slug, data, body };
}

const contents = [
  '# apple_liquid_glass',
  '',
  'The documentation of apple_liquid_glass, of the liquid_glass_renderer under it and of',
  'apple_liquid_glass_test. `dart run apple_liquid_glass:docs` searches and shows it.',
];
for (const topic of topics) {
  for (const group of topic.groups) {
    const lines = [];
    for (const { slug } of group.pages) {
      const file = contentOf(slug);
      if (!file) continue;
      const entry = entryOf(slug, file);
      const names = symbolsOfPage(slug).map((symbol) => symbol.name);
      const head = [
        `title: ${entry.data.title}`,
        ...(searchWords[slug] ? [`words: ${searchWords[slug].join(', ')}`] : []),
        ...(names.length > 0 ? [`names: ${names.join(', ')}`] : []),
      ];
      files.set(`pages/${slug}.md`, `---\n${head.join('\n')}\n---\n\n${pageMarkdown(entry, links)}`);
      lines.push(`- [${slug}](pages/${slug}.md): ${entry.data.title}. ${entry.data.description}`);
    }
    if (lines.length > 0) contents.push('', `## ${topic.title}: ${group.title}`, '', ...lines);
  }
}
files.set('index.md', `${contents.join('\n')}\n`);

const present = ['pages', 'index.md'].flatMap((name) => {
  const at = path.join(root, name);
  if (!fs.existsSync(at)) return [];
  if (fs.statSync(at).isFile()) return [name];
  return fs
    .readdirSync(at, { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile())
    .map((entry) => path.relative(root, path.join(entry.parentPath, entry.name)));
});
const stale = present.filter((file) => !files.has(file));
const changed = [...files]
  .filter(([file, text]) => !present.includes(file) || fs.readFileSync(path.join(root, file), 'utf8') !== text)
  .map(([file]) => file);

if (check) {
  if (changed.length + stale.length > 0) {
    console.error(
      `packages/apple_liquid_glass/doc is behind the code and the pages: ${[...changed, ...stale].slice(0, 12).join(', ')}` +
        `${changed.length + stale.length > 12 ? ', ...' : ''}. Run \`npm run package-docs\`.`,
    );
    process.exit(1);
  }
  console.log(`packages/apple_liquid_glass/doc holds what the site says: ${files.size} files.`);
} else {
  for (const file of stale) fs.rmSync(path.join(root, file));
  for (const file of changed) {
    fs.mkdirSync(path.dirname(path.join(root, file)), { recursive: true });
    fs.writeFileSync(path.join(root, file), files.get(file));
  }
  const size = [...files.values()].reduce((sum, text) => sum + Buffer.byteLength(text), 0);
  console.log(`${files.size} files, ${Math.round(size / 1024)} KB: ${changed.length} written, ${stale.length} removed.`);
}
