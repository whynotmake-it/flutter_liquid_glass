import { anchorOf, kindInWords, libraryName } from './model.mjs';
import { inlineText, plain } from './text.mjs';

function brief(entry) {
  const text = inlineText(entry.signature).replace(/\s*\n\s*/g, ' ');
  if (text.length <= 130 || !entry.params?.length) return text;
  const head = text.slice(0, text.indexOf('('));
  const required = entry.params.filter((param) => param.required).map((param) => param.name);
  const others = entry.params.length - required.length;
  return `${head}(${[...required, others > 0 && `${others} more`].filter(Boolean).join(', ')})`;
}

/** What the hover card of a symbol and of each of its members says. */
export function cardsOf(symbol) {
  const library = libraryName(symbol.home);
  const card = (entry, kind) => ({
    name: entry.name,
    kind,
    signature: brief(entry),
    summary: plain(entry.summary),
    library,
  });
  const cards = { '': card(symbol, kindInWords(symbol)) };
  for (const member of symbol.members) cards[anchorOf(member.id)] = card(member, member.kind);
  for (const value of symbol.values ?? []) cards[anchorOf(value.id)] = card(value, 'value');
  for (const constructor of symbol.constructors) cards[anchorOf(constructor.id)] = card(constructor, 'constructor');
  return cards;
}
