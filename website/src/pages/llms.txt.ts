import type { APIRoute } from 'astro';
import { getCollection } from 'astro:content';
import { absoluteUrl } from '../lib/markdown.mjs';
import { topics } from '../nav.mjs';
import { site } from '../site.mjs';

export const GET: APIRoute = async () => {
  const docs = new Map((await getCollection('docs')).map((entry) => [entry.id, entry]));
  const lines = [
    `# ${site.title}`,
    '',
    `> ${site.description}`,
    '',
    'Each page is Markdown at its address below. Every code sample is compiled against the packages.',
    '',
    `- [Every page in one file](${absoluteUrl('/llms-full.txt')})`,
    `- [Every public name with its signature](${absoluteUrl('/llms-api.txt')})`,
  ];
  for (const topic of topics) {
    for (const group of topic.groups) {
      const pages = group.pages.filter((page) => docs.has(page.slug));
      if (pages.length === 0) continue;
      lines.push('', `## ${topic.title}: ${group.title}`, '');
      for (const page of pages) {
        const about = docs.get(page.slug)!.data.description;
        lines.push(`- [${page.title}](${absoluteUrl(`/${page.slug}/index.md`)})${about ? `: ${about}` : ''}`);
      }
    }
  }
  return new Response(`${lines.join('\n')}\n`, { headers: { 'content-type': 'text/plain; charset=utf-8' } });
};
