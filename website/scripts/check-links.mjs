// node scripts/check-links.mjs [dist]
// Fails when a page of the built site links to a page, file or anchor of the site that is not there.
import fs from 'node:fs';
import path from 'node:path';
import { site } from '../src/site.mjs';

const root = path.resolve(process.argv[2] ?? 'dist');
const base = site.base.replace(/\/$/, '');
const files = fs.readdirSync(root, { recursive: true }).map(String);
const known = new Set(files.map((file) => `/${file.split(path.sep).join('/')}`));
const pages = files.filter((file) => file.endsWith('.html'));

const decode = (text) => text.replaceAll('&amp;', '&').replaceAll('&#38;', '&').replaceAll('&quot;', '"').replaceAll('&#39;', "'");
const read = new Map();
function page(file) {
  if (!read.has(file)) {
    const html = fs.readFileSync(path.join(root, file), 'utf8').replace(/<script[\s\S]*?<\/script>/g, '');
    const ids = new Set([...html.matchAll(/\s(?:id|name)="([^"]*)"/g)].map((match) => decode(match[1])));
    const links = [...html.matchAll(/\s(?:href|src|poster|data-src|data-video)="([^"]*)"/g)].map((match) => decode(match[1]));
    read.set(file, { ids, links });
  }
  return read.get(file);
}

const problems = new Map();
const report = (target, from) => problems.set(target, [...(problems.get(target) ?? []), from]);

for (const file of pages) {
  const here = `/${file.replace(/index\.html$/, '')}`;
  for (const link of new Set(page(file).links)) {
    if (!link || /^(?:[a-z][a-z+.-]*:|\/\/)/i.test(link)) continue;
    const url = new URL(link, `http://site${base}${here}`);
    if (base && !url.pathname.startsWith(`${base}/`) && url.pathname !== base) {
      report(`${link} (outside ${base}/)`, here);
      continue;
    }
    const target = decodeURIComponent(url.pathname.slice(base.length)) || '/';
    const found = [target, `${target}index.html`, `${target}.html`, `${target}/index.html`].find((name) => known.has(name));
    if (!found) {
      report(target, here);
      continue;
    }
    if (!url.hash || !found.endsWith('.html')) continue;
    const anchor = decodeURIComponent(url.hash.slice(1));
    if (anchor && anchor !== '_top' && !page(found.slice(1)).ids.has(anchor)) report(`${target}#${anchor}`, here);
  }
}

for (const [target, from] of [...problems].sort()) {
  console.error(`${target}\n  from ${from.slice(0, 3).join(', ')}${from.length > 3 ? ` and ${from.length - 3} more` : ''}`);
}
console.log(`${pages.length} pages, ${problems.size} broken links`);
process.exit(problems.size > 0 ? 1 : 0);
