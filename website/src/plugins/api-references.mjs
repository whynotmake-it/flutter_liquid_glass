import { href } from '../site.mjs';
import { api, apiPath, resolveName } from '../lib/data.mjs';

const ours = /^(Glass|RawGlass|LiquidGlass|FakeGlass|FlatGlass|AdaptiveGlass|Liquid[A-Z]|RenderLiquid|Motion[A-Z]|showGlass|glass[A-Z]\w*Route|MotionValue|withSpring)/;

/**
 * Links inline code that names a public API to its reference page, and reports
 * a name of ours that the packages do not have. Cells of a table with three
 * columns or more carry their column's name, for phones, where they stack.
 */
export function apiReferences() {
  return ({ fileURL }) => {
    if (!fileURL || Object.keys(api().symbols).length === 0) return;
    return {
      name: 'api-references',
      element: [
        {
          filter: ['table'],
          visit(node, ctx) {
            const rows = below(node, 'tr');
            const names = below(rows[0], 'th').map((cell) => ctx.textContent(cell).trim());
            if (names.length < 3) return;
            ctx.setProperty(node, 'class', 'stacks');
            for (const row of rows.slice(1)) {
              below(row, 'td').forEach((cell, index) => ctx.setProperty(cell, 'data-label', names[index]));
            }
          },
        },
        {
          filter: ['a'],
          visit(node, ctx) {
            const target = node.properties?.href;
            if (typeof target === 'string' && /^\/(?!\/)/.test(target)) ctx.setProperty(node, 'href', href(target));
          },
        },
        {
          filter: ['code'],
          visit(node, ctx) {
            const parent = ctx.parent(node);
            if (parent?.type === 'element' && parent.tagName === 'pre') return;
            const text = ctx.textContent(node).trim();
            if (text.length > 14 && !/\s/.test(text)) ctx.setField(node, 'children', broken(text));
            if (parent?.type === 'element' && parent.tagName === 'a') return;
            const found = resolveName(text);
            if (!found || found.missing) {
              const name = found ? `${text} (no member ${found.missing})` : text;
              if (found || (ours.test(text) && /^[\w$.]+(<[^()]*>)?(\(\))?$/.test(text))) report(fileURL, name);
              return;
            }
            const properties = found.url
              ? { href: found.url, class: 'api-ref' }
              : { href: href(apiPath(found.id)), 'data-api': found.id, class: 'api-ref' };
            ctx.wrapNode(node, { type: 'element', tagName: 'a', properties, children: [] });
          },
        },
      ],
    };
  };
}

const below = (node, tag) =>
  (node?.children ?? []).flatMap((child) => (child.tagName === tag ? [child] : below(child, tag)));

/** A long name with places to break between its words, for narrow columns. */
const broken = (name) =>
  name.split(/(?<=[a-z0-9])(?=[A-Z])|(?<=[./_])(?=\w)/).flatMap((part, index) => [
    ...(index > 0 ? [{ type: 'element', tagName: 'wbr', properties: {}, children: [] }] : []),
    { type: 'text', value: part },
  ]);

const reported = new Set();
function report(fileURL, name) {
  const file = decodeURIComponent(fileURL.pathname).split('/website/').pop();
  const line = `${file}: \`${name}\` is not in the public API`;
  if (reported.has(line)) return;
  reported.add(line);
  console.warn(`[api] ${line}`);
}

/** Under DOCS_STRICT=1 stops a build once every page is read, naming each unknown name. */
export function knownNames() {
  return {
    name: 'known-names',
    apply: 'build',
    buildEnd() {
      if (process.env.DOCS_STRICT === '1' && reported.size > 0) this.error([...reported].sort().join('\n'));
    },
  };
}
