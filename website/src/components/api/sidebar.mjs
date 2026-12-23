import { apiPath, breakable, libraryName, libraryPath, neighbours, packages } from './model.mjs';

const links = (libraries) => libraries.map((library) => ({ label: libraryName(library.uri), link: libraryPath(library.uri) }));

export function sidebarFor(symbol) {
  const start = { label: 'All names', link: '/api/' };
  if (!symbol) {
    return [start, ...packages().map((entry) => ({ label: entry.name, items: links(entry.libraries) }))];
  }
  const beside = neighbours(symbol);
  const own = packages().find((entry) => entry.name === symbol.package);
  return [
    start,
    { label: beside.title, items: beside.symbols.map((entry) => ({ label: breakable(entry.name), link: apiPath(entry.id) })) },
    { label: own.name, items: links(own.libraries) },
  ];
}
