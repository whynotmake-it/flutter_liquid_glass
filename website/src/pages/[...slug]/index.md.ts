import type { APIRoute, GetStaticPaths } from 'astro';
import { getCollection } from 'astro:content';
import { pageMarkdown } from '../../lib/markdown.mjs';

export const getStaticPaths: GetStaticPaths = async () =>
  (await getCollection('docs')).map((entry) => ({ params: { slug: entry.id.replace(/(^|\/)index$/, '') || undefined }, props: { entry } }));

export const GET: APIRoute = ({ props }) =>
  new Response(pageMarkdown(props.entry), { headers: { 'content-type': 'text/markdown; charset=utf-8' } });
