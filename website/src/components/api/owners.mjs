import fs from 'node:fs';
import path from 'node:path';
import { guidePages } from '../../nav.mjs';

const checkout = path.resolve(process.cwd(), process.env.DOCS_CHECKOUT ?? '..');

const roots = {
  apple: 'packages/apple_liquid_glass/lib/src/',
  motion: 'packages/apple_liquid_glass/lib/src/motion/',
  laws: 'packages/apple_liquid_glass/lib/src/motion_laws/',
  renderer: 'packages/liquid_glass_renderer/lib/src/',
  test: 'packages/apple_liquid_glass_test/lib/src/',
};

function expand(entry) {
  const at = entry.indexOf(':');
  const root = roots[entry.slice(0, at)];
  if (!root) throw new Error(`nav.mjs: unknown source root in "${entry}"`);
  return root + entry.slice(at + 1);
}

const owners = guidePages.flatMap((page) => (page.api ?? []).map((entry) => ({ page, entry, path: expand(entry) })));

/** The entries of nav.mjs that name source files, with the full path each stands for. */
export const ownerEntries = owners;

const owns = (path, file) =>
  path.endsWith('.dart') ? file === path : file.startsWith(path.endsWith('/') ? path : `${path}/`);

const libraries = new Map();

/** The library a file is a part of, or the file itself. */
export function libraryOf(file) {
  if (libraries.has(file)) return libraries.get(file);
  const source = path.join(checkout, file);
  const text = fs.existsSync(source) ? fs.readFileSync(source, 'utf8') : '';
  const uri = /^part of '([^']+)';/m.exec(text)?.[1];
  const library = uri ? path.posix.join(path.posix.dirname(file), uri) : file;
  libraries.set(file, library);
  return library;
}

const held = new Map();

function ownerOf(file) {
  let best = null;
  for (const owner of owners) {
    if (owns(owner.path, file) && (!best || owner.path.length > best.path.length)) best = owner;
  }
  return best;
}

/**
 * The entry of nav.mjs that owns a source file, or null: its own, or else its
 * library's where the file is a part.
 */
export function entryOf(file) {
  if (!held.has(file)) held.set(file, ownerOf(file) ?? ownerOf(libraryOf(file)));
  return held.get(file);
}

/** The guide page that explains the names a source file declares, or null. */
export const pageOf = (file) => entryOf(file)?.page ?? null;
