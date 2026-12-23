import { apiSlug } from '../../lib/data.mjs';
import { allSymbols, librarySlug, packages } from './model.mjs';

export const symbolPaths = () =>
  allSymbols().map((symbol) => ({
    params: { package: symbol.package, name: apiSlug(symbol.id).split('/')[1] },
    props: { symbol },
  }));

export const libraryPaths = () =>
  packages().flatMap((entry) =>
    entry.libraries.map((library) => ({
      params: { package: entry.name, name: librarySlug(library.uri) },
      props: { library, package: entry },
    })),
  );
