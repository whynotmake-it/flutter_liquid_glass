export type Token = { text: string; kind: 'type' | 'name' | 'soft' | 'number' | 'word' | 'string' | 'break'; mark?: boolean };
export type Arg = { label?: string; value: Code; mark?: boolean };
export type Code =
  | { is: 'call'; name: string; args: Arg[]; fixed: boolean }
  | { is: 'list'; items: Code[] }
  | { is: 'leaf'; tokens: Token[]; fixed: boolean };

const pageWidth = 80;

export const call = (name: string, args: (Arg | null | undefined | false)[] = [], fixed = true): Code => ({
  is: 'call',
  name,
  args: args.filter((arg): arg is Arg => Boolean(arg)),
  fixed,
});
export const list = (items: Code[]): Code => ({ is: 'list', items });
export const number = (value: number): Code => ({
  is: 'leaf',
  fixed: true,
  tokens: [{ text: String(Number(value.toFixed(4))), kind: 'number' }],
});
export const word = (text: string): Code => ({ is: 'leaf', fixed: true, tokens: [{ text, kind: 'word' }] });
export const name = (text: string, fixed = true): Code => ({ is: 'leaf', fixed, tokens: nameTokens(text) });
export const hex = (text: string): Code => ({ is: 'leaf', fixed: true, tokens: [{ text, kind: 'number' }] });

export const string = (text: string): Code => ({
  is: 'leaf',
  fixed: true,
  tokens: [{ text: `'${text.replace(/[\\'$]/g, '\\$&')}'`, kind: 'string' }],
});

function nameTokens(text: string): Token[] {
  return text.split('.').flatMap((part, index) => [
    ...(index ? [{ text: '.', kind: 'soft' as const }] : []),
    { text: part, kind: /^[A-Z]/.test(part) ? ('type' as const) : ('name' as const) },
  ]);
}

const childrenOf = (code: Code): Code[] =>
  code.is === 'call' ? code.args.map((arg) => arg.value) : code.is === 'list' ? code.items : [];

const isFixed = (code: Code): boolean =>
  (code.is === 'list' ? code.items.length > 0 : code.fixed) && childrenOf(code).every(isFixed);

function namedIn(code: Code): number {
  const own = code.is === 'call' ? code.args.filter((arg) => arg.label).length : 0;
  return own + childrenOf(code).reduce((sum, child) => sum + namedIn(child), 0);
}

function splits(code: Code): boolean {
  if (childrenOf(code).some(splits)) return true;
  if (code.is !== 'call') return false;
  const own = code.args.filter((arg) => arg.label).length;
  const all = namedIn(code);
  return own > 0 && all > own && all >= 3;
}

const soft = (text: string): Token => ({ text, kind: 'soft' });
const marked = (tokens: Token[], mark?: boolean): Token[] =>
  mark ? tokens.map((token) => ({ ...token, mark: true })) : tokens;

function flat(code: Code): Token[] {
  if (code.is === 'leaf') return code.tokens;
  const parts =
    code.is === 'list'
      ? code.items.map(flat)
      : code.args.map((arg) => marked([...labelOf(arg), ...flat(arg.value)], arg.mark));
  const inner = parts.flatMap((part, index) => (index ? [soft(', '), ...part] : part));
  return code.is === 'list' ? [soft('['), ...inner, soft(']')] : [...nameTokens(code.name), soft('('), ...inner, soft(')')];
}

const labelOf = (arg: Arg): Token[] => (arg.label ? [{ text: arg.label, kind: 'name' }, soft(': ')] : []);
const widthOf = (tokens: Token[]) => tokens.reduce((sum, token) => sum + token.text.length, 0);
const line = (indent: number): Token => ({ text: `\n${' '.repeat(indent)}`, kind: 'break' });

function lay(code: Code, indent: number, column: number, after: number, width: number): Token[] {
  const one = flat(code);
  if (childrenOf(code).length === 0 || (!splits(code) && column + widthOf(one) + after <= width)) return one;
  const inner = indent + 2;
  const rows =
    code.is === 'list'
      ? code.items.map((item) => lay(item, inner, inner, 1, width))
      : code.args.map((arg) => {
          const label = labelOf(arg);
          return marked([...label, ...lay(arg.value, inner, inner + widthOf(label), 1, width)], arg.mark);
        });
  const [open, close] = code.is === 'list' ? [[soft('[')], soft(']')] : [[...nameTokens(code.name), soft('(')], soft(')')];
  return [...open, ...rows.flatMap((row) => [line(inner), ...row, soft(',')]), line(indent), close];
}

function withConst(code: Code): Code {
  if (code.is === 'leaf') return code;
  if (isFixed(code)) {
    return code.is === 'call' ? { ...code, name: `const ${code.name}` } : code;
  }
  return code.is === 'list'
    ? { ...code, items: code.items.map(withConst) }
    : { ...code, args: code.args.map((arg) => ({ ...arg, value: withConst(arg.value) })) };
}

/** The code as `dart format` lays it out, `const` where the whole of a call is constant. */
export function layOut(
  code: Code,
  { constant = false, indent = 0, column = indent, after = 0, width = pageWidth } = {},
): Token[] {
  const tokens = lay(constant ? withConst(code) : code, indent, column, after, width);
  return tokens.flatMap((token) =>
    token.text.startsWith('const ')
      ? [{ text: 'const ', kind: 'word' as const, mark: token.mark }, { ...token, text: token.text.slice(6), kind: 'type' as const }]
      : [token],
  );
}

export const textOf = (tokens: Token[]) => tokens.map((token) => token.text).join('');

const escape = (text: string) => text.replace(/&/g, '&amp;').replace(/</g, '&lt;');

export function htmlOf(tokens: Token[]): string {
  let html = '';
  let open = false;
  for (const token of tokens) {
    const mark = Boolean(token.mark) && token.kind !== 'break';
    if (mark !== open) html += mark ? '<mark>' : '</mark>';
    open = mark;
    html += token.kind === 'break' ? token.text : `<span class="d-${token.kind}">${escape(token.text)}</span>`;
  }
  return open ? `${html}</mark>` : html;
}

const words = new Set(['import', 'class', 'extends', 'const', 'super', 'return', 'final', 'required', 'this']);

/** The tokens of plain Dart that no value of the reader's goes into. */
export function tokensOf(dart: string): Token[] {
  return [...dart.matchAll(/\n\s*|'[^']*'|@?\w+|[^\w']+?(?=\n|'|@?\w|$)/g)].map(([text]) => {
    if (text.startsWith('\n')) return { text, kind: 'break' };
    if (text.startsWith("'")) return { text, kind: 'string' };
    if (words.has(text)) return { text, kind: 'word' };
    if (/^[A-Z]/.test(text)) return { text, kind: 'type' };
    return { text, kind: /^\w/.test(text) ? 'name' : 'soft' };
  });
}
