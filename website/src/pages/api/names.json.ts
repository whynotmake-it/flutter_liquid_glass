import type { APIRoute } from 'astro';
import { getCollection } from 'astro:content';
import { apiSlug } from '../../lib/data.mjs';
import { allSymbols, isBoilerplate, kindWord, packages } from '../../components/api/model.mjs';
import { planOf } from '../../components/api/plan.mjs';
import { plain } from '../../components/api/text.mjs';
import { guidePages, topics } from '../../nav.mjs';
import { searchWords } from '../../search-words.mjs';

/** The palette's index: `[name, kind, package, summary, members, slug where it is not the name]`. */
export const GET: APIRoute = async () => {
  const owners = packages().map((entry: any) => entry.name);
  const kinds: string[] = [];
  const kindOf = (symbol: any) => {
    const word = kindWord(symbol);
    if (!kinds.includes(word)) kinds.push(word);
    return kinds.indexOf(word);
  };
  const names = allSymbols().map((symbol: any) => {
    const slug = apiSlug(symbol.id).split('/')[1];
    const members = [
      ...new Set([
        ...symbol.constructors.map((entry: any) => entry.name).filter((name: string) => name !== 'new'),
        ...(symbol.values ?? []).map((entry: any) => entry.name),
        ...(symbol.kind === 'function' ? planOf(symbol).params : []).map((entry: any) => entry.name),
        ...symbol.members.filter((entry: any) => !isBoilerplate(entry)).map((entry: any) => entry.name),
      ]),
    ];
    const summary = plain(symbol.summary);
    return [
      symbol.name,
      kindOf(symbol),
      owners.indexOf(symbol.package),
      summary.length > 120 ? `${summary.slice(0, 117).replace(/\s+\S*$/, '')}...` : summary,
      members.join(' '),
      ...(slug === symbol.name ? [] : [slug]),
    ];
  });
  const written = new Map((await getCollection('docs')).map((entry) => [entry.id, entry.data]));
  const strays = Object.keys(searchWords).filter((slug) => !guidePages.some((page: any) => page.slug === slug));
  if (strays.length > 0) throw new Error(`src/search-words.mjs names pages the site does not have: ${strays.join(', ')}`);
  const pages = guidePages
    .filter((page: any) => written.has(page.slug))
    .map((page: any) => [
      page.title,
      page.slug,
      topics.find((topic: any) => topic.id === page.topic)!.title,
      written.get(page.slug)!.description ?? '',
      (searchWords as Record<string, string[]>)[page.slug] ?? [],
    ]);
  return new Response(JSON.stringify({ packages: owners, kinds, names, pages }));
};
