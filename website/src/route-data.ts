import { defineRouteMiddleware, type StarlightRouteData } from '@astrojs/starlight/route-data';
import { topicOf } from './nav.mjs';
import { site } from './site.mjs';

type Entry = StarlightRouteData['sidebar'][number];
type Link = Extract<Entry, { type: 'link' }>;

const flat = (entries: Entry[]): Link[] =>
  entries.flatMap((entry) => (entry.type === 'link' ? [entry] : flat(entry.entries)));

export const onRequest = defineRouteMiddleware((context) => {
  const route = context.locals.starlightRoute;
  const base = site.base.endsWith('/') ? site.base : `${site.base}/`;
  const path = context.url.pathname.startsWith(base) ? context.url.pathname.slice(base.length) : context.url.pathname;
  const topic = topicOf(path);
  const group = route.sidebar.find((entry) => entry.type === 'group' && entry.label === topic?.title);
  if (group?.type !== 'group') return;
  route.sidebar = group.entries.map((entry) => (entry.type === 'group' ? { ...entry, collapsed: false } : entry));
  const links = flat(route.sidebar);
  const at = links.findIndex((link) => link.isCurrent);
  route.pagination = {
    prev: at > 0 ? links[at - 1] : undefined,
    next: at >= 0 && at < links.length - 1 ? links[at + 1] : undefined,
  };
});
