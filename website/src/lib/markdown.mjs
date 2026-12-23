import { aboutNeighbors, api, apiPath, neighborsOf, resolveName, samples } from './data.mjs';
import { shortValue, symbolsOfPage } from '../components/api/model.mjs';
import { href, repoFile, site, sourceUrl } from '../site.mjs';

const absolute = (path) => new URL(href(path), site.url).href;
const joined = (parts) => (parts ?? []).map((part) => (typeof part === 'string' ? part : part.text)).join('');

/**
 * Where the links of a page lead: to a name of the API, to another page and
 * to a file of the repository, each with the text it stands under.
 */
const siteLinks = {
  api: (id, text) => `[${text}](${absolute(apiPath(id))})`,
  page: (path, text) => `[${text}](${absolute(path)})`,
  source: (path, line, text) => `[${text}](${sourceUrl(path, line)})`,
};
let links = siteLinks;

const linkedText = String.raw`\[((?:[^\[\]]|\[[^\[\]]*\])*)\]`;
const linked = (text) =>
  text.replace(new RegExp(String.raw`${linkedText}\(api:([^)]+)\)`, 'g'), (_, text, id) =>
    links.api(decodeURIComponent(id), text),
  );
const oneLine = (text) => linked(text ?? '').replace(/\s*\n\s*/g, ' ').trim();
const fence = (code, lang = 'dart') => `\`\`\`${lang}\n${code.trimEnd()}\n\`\`\``;

const braces = String.raw`\{(?:[^{}]|\{(?:[^{}]|\{(?:[^{}]|\{[^{}]*\})*\})*\})*\}`;
const attribute = new RegExp(String.raw`([a-zA-Z]+)(?:=(?:"([^"]*)"|(${braces})))?`, 'g');
const componentTag = new RegExp(String.raw`<([A-Z]\w*)((?:\s+[a-zA-Z]+(?:=(?:"[^"]*"|${braces}))?)*)\s*/>`, 'g');

function attributesOf(tag) {
  const attributes = {};
  for (const [, name, quoted, braced] of tag.matchAll(attribute)) {
    attributes[name] = quoted ?? braced?.slice(1, -1) ?? true;
  }
  return attributes;
}

const symbolOf = (name) => resolveName(name)?.symbol;
const row = (name, type, about, value) =>
  `- \`${name}\`: \`${type}\`${shortValue(value) ? `, by default \`${value}\`` : ''}${about ? `. ${about}` : ''}`;

const components = {
  Demo({ id, alt, caption, region, code }) {
    const demo = samples().demos[id];
    const text = [alt && `*Recording: ${alt}*`, caption?.replace(/<[^>]+>/g, '')].filter(Boolean).join('\n\n');
    if (!demo || code === 'none') return text;
    const shown = (region ? demo.regions[region] : demo.full) ?? demo.code;
    const neighbors = neighborsOf(shown).map((names) => {
      const linked = names.map(({ name, target }) => {
        const { path, line } = repoFile(target);
        return links.source(path, line, `\`${name}\``);
      });
      return `${linked.length > 1 ? `${linked.slice(0, -1).join(', ')} and ${linked.at(-1)}` : linked[0]} ${aboutNeighbors(names)}`;
    });
    return [text, fence(shown.text), ...neighbors].filter(Boolean).join('\n\n');
  },
  Code({ code, lang, title }) {
    const text = new Function('address', `return ${code}`)(absolute);
    return [title && `${title}:`, fence(text, lang)].filter(Boolean).join('\n\n');
  },
  Tune({ alt, caption }) {
    return [`*Live glass on the page: ${alt}*`, caption].filter(Boolean).join('\n\n');
  },
  Levels(levels) {
    const names = { stock: 'As iOS draws it', style: 'Style', parts: 'Your parts', raw: 'Raw' };
    return Object.entries(names)
      .filter(([level]) => levels[level] && samples().demos[levels[level]])
      .map(([level, name]) => {
        const demo = samples().demos[levels[level]];
        return `${name}:\n\n${fence((demo.regions.look ?? demo.code).text)}`;
      })
      .join('\n\n');
  },
  Source({ path, region }) {
    const source = samples().sources[region ? `${path}#${region}` : path];
    return `${links.source(path, undefined, path)}${source ? `\n\n${fence(source.text)}` : ''}`;
  },
  Params({ of, constructor: chosen }) {
    const symbol = symbolOf(of);
    if (!symbol) return '';
    const name = typeof chosen === 'string' ? chosen : of.split('.')[1];
    const callable = name
      ? [...symbol.constructors, ...symbol.members].find((entry) => entry.name === name)
      : symbol.params
        ? symbol
        : (symbol.constructors.find((entry) => entry.name === 'new') ?? symbol.constructors[0]);
    return (callable?.params ?? [])
      .filter((param) => param.name !== 'key')
      .map((param) => row(param.name, joined(param.type), oneLine(param.doc.split('\n\n')[0]), param.default))
      .join('\n');
  },
  Fields({ of }) {
    return (symbolOf(of)?.members ?? [])
      .filter((member) => ['field', 'getter'].includes(member.kind) && !member.static && member.name !== 'hashCode')
      .map((member) => row(member.name, joined(member.returns), oneLine(member.summary)))
      .join('\n');
  },
  Values({ of }) {
    const symbol = symbolOf(of);
    const values = symbol?.values ?? symbol?.members.filter((member) => member.static && member.kind === 'field') ?? [];
    return values.map((value) => `- \`${value.name}\`: ${oneLine(value.summary)}`).join('\n');
  },
  Subtypes({ of }) {
    const { symbols } = api();
    return (symbolOf(of)?.subtypes ?? []).map((id) => named(symbols[id])).join('\n');
  },
};

const named = (symbol) => `- ${links.api(symbol.id, symbol.name)}: ${oneLine(symbol.summary)}`;

/**
 * A page as Markdown a reader without the site's components can use, its links
 * written by [to].
 */
export function pageMarkdown(entry, to = siteLinks) {
  links = to;
  const slug = entry.id.replace(/\/index$/, '');
  const parts = entry.body.split(/(^```[\s\S]*?^```[^\n]*$)/m).map((part, index) => {
    if (index % 2 === 1) return part;
    return part
      .replace(/^import .*;?$\n?/gm, '')
      .replace(/^export const [\s\S]*?^[}\])]*;$\n?/gm, '')
      .replace(/\{\/\*[\s\S]*?\*\/\}/g, '')
      .replace(/<ApiIndex[^>]*\/>/g, () => symbolsOfPage(slug).map(named).join('\n'))
      .replace(componentTag, (_, name, tag) => components[name]?.(attributesOf(tag)) ?? '')
      .replace(/<Aside([^>]*)>([\s\S]*?)<\/Aside>/g, (_, tag, text) => {
        const { type = 'note', title = type[0].toUpperCase() + type.slice(1) } = attributesOf(tag);
        return `**${title}** ${text.trim()}`;
      })
      .replace(/<(svg|style|script)[\s\S]*?<\/\1>/g, '')
      .replace(/<TabItem label="([^"]*)"[^>]*>/g, '**$1**')
      .replace(/<\/?(?:figure|figcaption|div|span|details|summary|section|Steps|Tabs|TabItem|p)\b[^>]*>/g, '')
      .replace(new RegExp(String.raw`${linkedText}\((\/[^)]*)\)`, 'g'), (_, text, path) => links.page(path, text));
  });
  const body = parts.join('').replace(/\n{3,}/g, '\n\n').trim();
  return `# ${entry.data.title}\n\n${entry.data.description ? `${entry.data.description}\n\n` : ''}${body}\n`;
}

export const absoluteUrl = absolute;
