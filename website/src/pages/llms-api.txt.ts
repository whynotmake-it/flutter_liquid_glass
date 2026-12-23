import type { APIRoute } from 'astro';
import { grouped, importOf, packages, allSymbols } from '../components/api/model.mjs';
import { apiPath } from '../lib/data.mjs';
import { absoluteUrl } from '../lib/markdown.mjs';

type Part = string | { text: string };
const joined = (parts: Part[]) => parts.map((part) => (typeof part === 'string' ? part : part.text)).join('');
const plain = (text: string) => text.replace(/\[([^\]]*)\]\([^)]*\)/g, '$1').replace(/\s*\n\s*/g, ' ');

export const GET: APIRoute = () => {
  const lines: string[] = [];
  for (const { name, version } of packages()) {
    lines.push(`# ${name} ${version}`, '');
    for (const group of grouped(allSymbols().filter((symbol) => symbol.package === name))) {
      lines.push(`## ${group.title}`, '');
      for (const symbol of group.symbols) {
        lines.push(`### ${symbol.name}`, '', `import '${importOf(symbol)}'; ${absoluteUrl(apiPath(symbol.id))}`, '', plain(symbol.summary), '');
        const callables = symbol.constructors.length > 0 ? symbol.constructors : [symbol];
        lines.push('```dart', ...callables.map((callable: { signature: Part[] }) => joined(callable.signature)), '```', '');
      }
    }
  }
  return new Response(lines.join('\n'), { headers: { 'content-type': 'text/plain; charset=utf-8' } });
};
