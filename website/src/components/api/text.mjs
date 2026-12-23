import { markdownToHtml } from 'satteri';
import { apiPath, resolveName } from '../../lib/data.mjs';
import { href } from '../../site.mjs';

const entities = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' };
export const escapeHtml = (text) => String(text).replace(/[&<>"]/g, (char) => entities[char]);
const unescapeHtml = (text) =>
  text.replace(/&(amp|lt|gt|quot|#39);/g, (_, name) => ({ amp: '&', lt: '<', gt: '>', quot: '"', '#39': "'" })[name]);

const refLink = (id, inner, own) => {
  const here = own && id.startsWith(`${own}#`) ? `#${encodeURIComponent(id.slice(own.length + 1))}` : href(apiPath(id));
  return `<a class="api-ref" href="${here}" data-api="${escapeHtml(id)}">${inner}</a>`;
};

/** Signature runs as HTML, each name a link. */
export const inlineHtml = (inline, own) =>
  (inline ?? [])
    .map((part) => {
      if (typeof part === 'string') return escapeHtml(part);
      const text = escapeHtml(part.text);
      if (part.ref) return part.ref === own ? text : refLink(part.ref, text, own);
      return part.url ? `<a href="${escapeHtml(part.url)}">${text}</a>` : text;
    })
    .join('');

export const inlineText = (inline) =>
  (inline ?? []).map((part) => (typeof part === 'string' ? part : part.text)).join('');

const headingSlug = (text) =>
  `about-${text
    .replace(/<[^>]*>|&[a-z#0-9]+;/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '')}`;

/** The headings a doc comment brings to its page's table of contents. */
export const docHeadings = (markdown, shift = 2) =>
  docParts(markdown)
    .flatMap((part) => (part.text ?? '').split('\n'))
    .map((line) => /^(#{1,6})\s+(.+)$/.exec(line))
    .filter(Boolean)
    .map(([, marks, text]) => ({ depth: marks.length + shift, slug: headingSlug(plain(text)), text: plain(text) }));

/** Doc comment Markdown as HTML, `api:` links and names in code linked to their pages. */
export function docHtml(markdown, own, shift = 2) {
  if (!markdown) return '';
  const { html } = markdownToHtml(markdown, { features: { smartPunctuation: false } });
  return html
    .replace(/<h([1-6])[^>]*>([\s\S]*?)<\/h\1>/g, (_, level, inner) => {
      const tag = `h${Math.min(6, Number(level) + shift)}`;
      return `<${tag} id="${headingSlug(inner)}">${inner}</${tag}>`;
    })
    .replace(/<pre[\s\S]*?<\/pre>|<a href="([^"]*)">([\s\S]*?)<\/a>|<code>([^<]*)<\/code>/g, (whole, url, inner, code) => {
      if (url?.startsWith('api:')) return refLink(decodeURIComponent(unescapeHtml(url.slice(4))), inner, own);
      if (code === undefined) return whole;
      const found = resolveName(unescapeHtml(code));
      if (!found || found.missing || found.url || found.id === own) return whole;
      return refLink(found.id, whole, own);
    });
}

export function firstParagraph(markdown) {
  const lines = [];
  for (const line of (markdown ?? '').trimStart().split('\n')) {
    if (line.trim() === '' || line.trimStart().startsWith('```')) break;
    lines.push(line);
  }
  return lines.join('\n');
}

/** The first sentence, and of a long one what stands before its colon. */
export function firstSentence(markdown) {
  const text = firstParagraph(markdown).replace(/\s+/g, ' ');
  const sentence = text.match(/^.*?\.(?= |$)/)?.[0] ?? text;
  return sentence.length > 160 ? sentence.replace(/: .*$/, '.') : sentence;
}

/** Markdown without its marks, on one line. */
export const plain = (markdown) =>
  (markdown ?? '')
    .replace(/\[([^\]]*)\]\([^)]*\)/g, '$1')
    .replace(/[`*]/g, '')
    .replace(/\s+/g, ' ')
    .trim();

/** Doc text cut at its fenced samples, so that each renders with the site's own code block. */
export function docParts(markdown) {
  const parts = [];
  const fence = /^```([\w-]*)[^\n]*\n([\s\S]*?)^```[ \t]*$/gm;
  let from = 0;
  for (const match of (markdown ?? '').matchAll(fence)) {
    const before = markdown.slice(from, match.index).trim();
    if (before) parts.push({ text: before });
    if (match[2].trim()) parts.push({ code: match[2].replace(/\n$/, ''), lang: match[1] || 'text' });
    from = match.index + match[0].length;
  }
  const rest = (markdown ?? '').slice(from).trim();
  if (rest) parts.push({ text: rest });
  return parts;
}

/**
 * A callable as code: one parameter per line where the declaration does not
 * fit one, each parameter's name linked by `linkOf`.
 */
export function callHtml({ head, params, tail = '', own, linkOf, broken }) {
  const named = params.some((param) => param.named);
  const optional = params.findIndex((param) => param.named || !param.required);
  const parts = params.map((param) => {
    const link = linkOf?.(param);
    const name = link ? `<a class="api-param" href="${link}">${escapeHtml(param.name)}</a>` : `<b>${escapeHtml(param.name)}</b>`;
    const value = param.default === undefined ? '' : `<i> = ${escapeHtml(param.default)}</i>`;
    return `${param.named && param.required ? '<i>required </i>' : ''}${inlineHtml(param.type, own)} ${name}${value}`;
  });
  const [open, close] = named ? ['{', '}'] : ['[', ']'];
  if (!broken) {
    const line = parts.map((part, index) => `${index === optional ? open : ''}${part}`).join(', ');
    return `${head}(${line}${optional >= 0 ? close : ''})${tail}`;
  }
  const lines = parts.map((part, index) => `\n  ${part},${index === optional - 1 ? ` ${open}` : ''}`);
  return `${head}(${optional === 0 ? open : ''}${lines.join('')}\n${optional >= 0 ? close : ''})${tail}`;
}

const channels = (argb) => `#${argb.slice(2)}${argb.slice(0, 2)}`;

/** A value as HTML: runs of numbers on one line, colors with a swatch. */
export function valueHtml(value) {
  const dense = value.replace(/([[(])\s*((?:-?[\d.]+,\s*)+-?[\d.]*)\s*([\])])/g, (_, open, list, close) =>
    `${open}${list.trim().replace(/,$/, '').replace(/,\s*/g, ', ')}${close}`,
  );
  return escapeHtml(dense).replace(
    /Color\(0x([0-9a-fA-F]{8})\)/g,
    (code, argb) => `<span class="api-swatch" style="--c:${channels(argb)}"></span>${code}`,
  );
}

/** A type that may break after its angle brackets. */
export const typeHtml = (type, own) => inlineHtml(type, own).replaceAll('&lt;', '&lt;<wbr>');

/** One line of Markdown as HTML, without the paragraph around it. */
export const lineHtml = (markdown) => docHtml(markdown).trim().replace(/^<p>([\s\S]*)<\/p>$/, '$1');
