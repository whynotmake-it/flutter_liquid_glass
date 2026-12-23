import fs from 'node:fs';
import path from 'node:path';

const generated = path.join(process.cwd(), 'src/generated');
const cache = new Map();

export function readGenerated(name, fallback) {
  const file = path.join(generated, name);
  if (!fs.existsSync(file)) return fallback;
  const stamp = fs.statSync(file).mtimeMs;
  const held = cache.get(name);
  if (held?.stamp === stamp) return held.value;
  const value = JSON.parse(fs.readFileSync(file, 'utf8'));
  cache.set(name, { stamp, value });
  return value;
}

export const api = () => readGenerated('api.json', { packages: [], symbols: {} });
export const samples = () => readGenerated('samples.json', { fences: {}, demos: {}, sources: {} });

const packageOrder = ['apple_liquid_glass', 'liquid_glass_renderer', 'apple_liquid_glass_test'];

const memberSets = new Map();
function membersOf(symbol) {
  let names = memberSets.get(symbol);
  if (names) return names;
  names = new Set();
  for (const entry of symbol.constructors ?? []) names.add(entry.id.split('#')[1]);
  for (const entry of symbol.members ?? []) names.add(entry.id.split('#')[1]);
  for (const entry of symbol.values ?? []) names.add(entry.id.split('#')[1]);
  for (const group of symbol.inherited ?? []) for (const entry of group.members) names.add(entry.name);
  memberSets.set(symbol, names);
  return names;
}

function inheritedRef(symbol, name) {
  for (const group of symbol.inherited ?? []) {
    const found = group.members.find((entry) => entry.name === name);
    if (found) return found.ref ?? found.url;
  }
  return null;
}

/** The id `Name` or `Name.member` written in prose stands for, or null. */
export function resolveName(text) {
  const { symbols } = api();
  const match = /^(?:const |new )?([A-Za-z_$][\w$]*)(?:<[^()]*>)?(?:\.([A-Za-z_$][\w$]*))?(?:\(\))?$/.exec(text);
  if (!match) return null;
  const [, name, member] = match;
  for (const pkg of packageOrder) {
    const symbol = symbols[`${pkg}/${name}`];
    if (!symbol) continue;
    if (!member) return { id: symbol.id, symbol };
    if (membersOf(symbol).has(member)) {
      const inherited = inheritedRef(symbol, member);
      if (inherited?.startsWith('http')) return { url: inherited, symbol };
      return { id: inherited ?? `${symbol.id}#${member}`, symbol, member };
    }
    return { missing: member, symbol };
  }
  return null;
}

let twins;
function twinsOf(symbols) {
  if (twins?.source === symbols) return twins.ids;
  const folded = new Map();
  for (const id of Object.keys(symbols)) folded.set(id.toLowerCase(), (folded.get(id.toLowerCase()) ?? 0) + 1);
  twins = { source: symbols, ids: folded };
  return folded;
}

/**
 * The folder of a symbol's page: its id, and its kind behind a lower-case
 * name that differs from another only by case, as hosts may fold case.
 */
export function apiSlug(symbol) {
  const { symbols } = api();
  const lowerCase = /\/[a-z_$][^/]*$/.test(symbol);
  if (!lowerCase || (twinsOf(symbols).get(symbol.toLowerCase()) ?? 0) < 2) return symbol;
  return `${symbol}-${symbols[symbol].kind.replaceAll(' ', '-')}`;
}

export function apiPath(id) {
  const [symbol, member] = id.split('#');
  return `/api/${apiSlug(symbol)}/${member ? `#${encodeURIComponent(member)}` : ''}`;
}

/**
 * What a sample takes from other files of the site, by file: the types it
 * names, or its functions where it names no type.
 *
 * @param {{ text: string, links: [number, number, string | null, string?][] }} sample
 * @returns {{ name: string, target: string }[][]}
 */
export function neighborsOf({ text, links }) {
  const files = new Map();
  for (const [start, end, target] of links) {
    if (!target?.startsWith('repo:')) continue;
    const file = target.split('#')[0];
    if (!files.has(file)) files.set(file, new Map());
    const names = files.get(file);
    const name = text.slice(start, end);
    if (!names.has(name)) names.set(name, target);
  }
  return [...files.values()].map((found) => {
    const names = [...found].map(([name, target]) => ({ name, target }));
    const types = names.filter(({ name }) => /^[A-Z]/.test(name));
    return types.length > 0 ? types : names;
  });
}

/** What to know about the names [neighborsOf] found in one file, after the names themselves. */
export const aboutNeighbors = (names) =>
  names[0].name === 'Photo'
    ? "is this site's set of pictures. Put an image of yours in its place."
    : `${names.length > 1 ? 'are' : 'is'} in a file beside this one.`;
