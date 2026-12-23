import { api, apiPath, resolveName } from '../../lib/data.mjs';
import { href } from '../../site.mjs';
import { pageOf } from './owners.mjs';

export const allSymbols = () => Object.values(api().symbols);
export const packages = () => {
  const order = ['apple_liquid_glass', 'liquid_glass_renderer', 'apple_liquid_glass_test'];
  return [...api().packages].sort((a, b) => order.indexOf(a.name) - order.indexOf(b.name));
};

const memo = (make) => {
  let source;
  let value;
  return () => {
    const now = api();
    if (source !== now) {
      value = make(now);
      source = now;
    }
    return value;
  };
};

const foldedIds = memo(({ symbols }) => new Set(Object.keys(symbols).map((id) => id.toLowerCase())));

export const packageOf = (uri) => uri.slice('package:'.length, uri.indexOf('/'));

/** The path segment of a library's page. A file system that folds case must not see it as a symbol's. */
export function librarySlug(uri) {
  const pkg = packageOf(uri);
  const slug = uri.slice(uri.indexOf('/') + 1).replace(/\.dart$/, '').replaceAll('/', '-');
  return foldedIds().has(`${pkg}/${slug}`.toLowerCase()) ? `${slug}-library` : slug;
}
export const libraryPath = (uri) => `/api/${packageOf(uri)}/${librarySlug(uri)}/`;
export const libraryName = (uri) => uri.slice(uri.indexOf('/') + 1).replace(/\.dart$/, '');

/** The library an app imports to use a symbol: the package's own where it has the name, else the widest. */
export function importOf(symbol) {
  const main = `package:${symbol.package}/${symbol.package}.dart`;
  const motion = `package:${symbol.package}/motion.dart`;
  return [main, motion].find((uri) => symbol.libraries.includes(uri)) ?? symbol.home;
}

export const ownerPage = (symbol) => pageOf(symbol.source.path);

const byPage = memo(({ symbols }) => {
  const pages = new Map();
  for (const symbol of Object.values(symbols)) {
    const page = ownerPage(symbol);
    if (!page) continue;
    if (!pages.has(page.slug)) pages.set(page.slug, []);
    pages.get(page.slug).push(symbol);
  }
  return pages;
});
export const symbolsOfPage = (slug) => byPage().get(slug) ?? [];

const byFile = memo(({ symbols }) => {
  const files = new Map();
  for (const symbol of Object.values(symbols)) {
    const list = files.get(symbol.source.path) ?? [];
    list.push(symbol);
    files.set(symbol.source.path, list);
  }
  return files;
});

/** The names a reader of one symbol most likely wants next. */
export function neighbours(symbol) {
  const page = ownerPage(symbol);
  const area = page ? symbolsOfPage(page.slug) : [];
  const file = byFile().get(symbol.source.path) ?? [symbol];
  const names = (list) => [...list].sort((a, b) => a.name.localeCompare(b.name, 'en', { sensitivity: 'base' }));
  if (area.length > 0 && area.length <= 36) return { title: page.title, symbols: names(area) };
  if (file.length > 3) return { title: symbol.source.path.split('/').pop(), symbols: names(file) };
  const sorted = names(area.length > 0 ? area : [symbol]);
  const at = sorted.indexOf(symbol);
  const from = Math.max(0, Math.min(at - 12, sorted.length - 24));
  return { title: page?.title ?? 'Beside it', symbols: sorted.slice(from, from + 24) };
}

export const groupOrder = [
  ['Widgets', ['widget']],
  ['Functions', ['function']],
  ['Routes', ['route']],
  ['Controllers and listenables', ['controller', 'listenable', 'state']],
  ['Styles and themes', ['style', 'theme']],
  ['Settings and shapes', ['settings', 'shape']],
  ['Metrics', ['metrics']],
  ['Renderers', ['renderer']],
  ['Interactions and input', ['interaction', 'input', 'event', 'intent']],
  ['Springs, curves and effects', ['animation', 'symbol effect', 'scroll physics']],
  ['Laws of motion', ['motion law']],
  ['Values', ['value', 'error', 'painter']],
  ['Namespaces', ['namespace']],
  ['Enums', ['enum']],
  ['Details', ['details']],
  ['Builders, callbacks and typedefs', ['builder', 'callback', 'typedef']],
  ['Render objects and layers', ['render object', 'layer']],
  ['Extensions', ['extension']],
  ['Constants', ['constant']],
  ['Debugging', ['debug']],
];

export function grouped(symbols) {
  const known = new Set(groupOrder.flatMap(([, categories]) => categories));
  const sorted = [...symbols].sort((a, b) => a.name.localeCompare(b.name, 'en', { sensitivity: 'base' }));
  const groups = groupOrder.map(([title, categories]) => ({
    title,
    symbols: sorted.filter(
      (symbol) => categories.includes(symbol.category) || (title === 'Values' && !known.has(symbol.category)),
    ),
  }));
  return groups.filter((group) => group.symbols.length > 0);
}

/** What a symbol is, in words: `Sealed class`, `Widget, an abstract class`. */
export function kindInWords(symbol) {
  const kind = [...symbol.modifiers, symbol.kind].join(' ');
  const article = /^[aeiou]/.test(kind) ? 'an' : 'a';
  const plain = ['value', 'enum', 'function', 'extension', 'constant', 'typedef', 'debug'].includes(symbol.category);
  const role = plain ? '' : symbol.category[0].toUpperCase() + symbol.category.slice(1);
  if (role) return `${role}, ${article} ${kind}`;
  return kind[0].toUpperCase() + kind.slice(1);
}

/** One word for lists. */
export const kindWord = (symbol) =>
  ({ value: symbol.kind, 'motion law': 'law', debug: symbol.kind })[symbol.category] ?? symbol.category;

/** The symbol an MDX component names, or a build error that names the page. */
export function requireSymbol(name, component, url) {
  const found = resolveName(name);
  if (!found?.symbol || found.member || found.missing) {
    throw new Error(`${url.pathname}: <${component}> names \`${name}\`, which is not in the public API`);
  }
  return found.symbol;
}

/** Applies `only` and `omit`, and stops the build on a name that is not there. */
export function pick(entries, { only, omit }, where) {
  const names = new Set(entries.map((entry) => entry.name));
  for (const name of [...(only ?? []), ...(omit ?? [])]) {
    if (!names.has(name)) throw new Error(`${where} has no \`${name}\`; it has ${[...names].join(', ')}`);
  }
  if (only) return only.map((name) => entries.find((entry) => entry.name === name));
  return entries.filter((entry) => !omit?.includes(entry.name));
}

export const isBoilerplate = (member) =>
  (member.docInherited && /^https?:/.test(member.overrides ?? '')) ||
  ['hashCode', 'operator ==', 'debugFillProperties', 'toString', 'toStringShort'].includes(member.name);

export { api, apiPath, href, resolveName };
export const linkTo = (id) => href(apiPath(id));

/** The part of an id after its symbol: the anchor on the page. */
export const anchorOf = (id) => id.slice(id.indexOf('#') + 1);

/** A value short enough to stand beside its type, and one a reader can look up: none that names a private constant. */
export const shortValue = (value) =>
  value !== undefined && value.length <= 72 && !/[\n]|(?<![\w$'])_\w/.test(value) ? value : undefined;

/**
 * The doc of a parameter, or else the clauses of its function's doc that name
 * it, but for the opening sentence of `above`, the text it stands under.
 */
export function aboutParam(param, above = '') {
  if (param.doc || !param.mention) return param.doc;
  const opening = above.replace(/\s+/g, ' ');
  const mention = param.mention
    .split(/(?<=(?<!e\.g|i\.e)[.!?])\s+(?=[A-Z[`])/)
    .filter((sentence) => !opening.startsWith(sentence))
    .join(' ');
  if (!mention) return '';
  const named = new RegExp(`\\b${param.name}\\b`);
  const clauses = mention.split(/;\s+(?![^()]*\))/);
  const kept = clauses.filter((clause) => named.test(clause.replace(/\]\([^)]*\)/g, ']')));
  if (kept.length === 0 || kept.length === clauses.length) return mention;
  const text = kept.join('; ');
  return `${text[0].toUpperCase()}${text.slice(1).replace(/[,;.\s]+$/, '')}.`;
}

/** A long name that may break at its humps. */
export const breakable = (name) => (name.length > 24 ? name.replace(/([a-z0-9])(?=[A-Z])/g, '$1\u200b') : name);
