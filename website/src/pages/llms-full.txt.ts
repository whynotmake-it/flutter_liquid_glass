import type { APIRoute } from 'astro';
import { getCollection } from 'astro:content';
import { absoluteUrl, pageMarkdown } from '../lib/markdown.mjs';
import { guidePages } from '../nav.mjs';

export const GET: APIRoute = async () => {
  const docs = new Map((await getCollection('docs')).map((entry) => [entry.id, entry]));
  const pages = guidePages.flatMap(({ slug }) => {
    const entry = docs.get(slug);
    return entry ? [`<!-- ${absoluteUrl(`/${slug}/`)} -->\n${pageMarkdown(entry)}`] : [];
  });
  return new Response(pages.join('\n'), { headers: { 'content-type': 'text/plain; charset=utf-8' } });
};
