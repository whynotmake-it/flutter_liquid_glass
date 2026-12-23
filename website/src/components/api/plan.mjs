import { aboutParam, anchorOf, api, breakable, isBoilerplate, linkTo } from './model.mjs';
import { callHtml, inlineHtml, inlineText } from './text.mjs';

const shape = (params) =>
  JSON.stringify(params.map((param) => [param.name, inlineText(param.type), param.required, param.default ?? null]));
const isField = (member) => ['field', 'getter', 'setter'].includes(member.kind);

/** A signature with its parameters left to the list under it. */
function headOf(callable) {
  const at = callable.signature.findIndex((part) => typeof part === 'string' && new RegExp(`\\b${callable.name}\\b`).test(part));
  if (at < 0) return callable.signature;
  const part = callable.signature[at];
  const end = part.search(new RegExp(`\\b${callable.name}\\b`)) + callable.name.length;
  const rest = [part.slice(end), ...callable.signature.slice(at + 1)];
  const generics = [];
  if (rest[0].startsWith('<')) {
    let depth = 0;
    for (const piece of rest) {
      if (typeof piece !== 'string') {
        generics.push(piece);
        continue;
      }
      let index = 0;
      for (; index < piece.length; index++) {
        if (piece[index] === '<') depth++;
        if (piece[index] === '>' && --depth === 0) break;
      }
      generics.push(piece.slice(0, index + 1));
      if (depth === 0) break;
    }
  }
  const open = callable.params.some((param) => param.named) ? '({ ... })' : '( ... )';
  return [...callable.signature.slice(0, at), part.slice(0, end), ...generics, open];
}

/**
 * What a symbol's page shows and in which order, each doc once: a parameter
 * that sets a field stands for the field, and a constructor that takes what
 * another takes says so.
 */
export function planOf(symbol) {
  const taken = new Set();
  const claim = (name) => {
    if (taken.has(name)) return undefined;
    taken.add(name);
    return name;
  };
  const titleOf = (entry) => (entry.name === 'new' ? `${symbol.name}()` : `${symbol.name}.${entry.name}()`);
  for (const constructor of symbol.constructors) claim(anchorOf(constructor.id));

  const fields = new Map(symbol.members.filter((member) => isField(member) && !member.static).map((member) => [member.id, member]));
  const explained = new Map();
  const absorbed = new Set();

  const paramEntry = (param, above) => {
    const field = fields.get(param.from);
    const stands = field && !explained.has(param.from) && field.doc === param.doc;
    let id;
    if (stands && inlineText(field.returns) === inlineText(param.type)) {
      absorbed.add(field.id);
      id = claim(field.name) ?? claim(`${field.name}-property`);
    }
    if (param.from && id) explained.set(param.from, id);
    const outside = param.from && !id ? (param.from.startsWith('http') ? param.from : linkTo(param.from)) : undefined;
    return {
      name: param.name,
      id,
      href: outside,
      type: param.type,
      value: param.default,
      required: param.required,
      deprecated: param.deprecated,
      doc: aboutParam(param, above),
      source: id ? field.source : undefined,
    };
  };

  const shapes = new Map();
  const constructors = symbol.constructors.map((constructor, index) => {
    const params = [...constructor.params.filter((param) => param.name !== 'key'), ...constructor.params.filter((param) => param.name === 'key')];
    const base = {
      title: titleOf(constructor),
      short: constructor.name === 'new' ? titleOf(constructor) : `.${constructor.name}()`,
      anchor: anchorOf(constructor.id),
      entry: constructor,
      words: [constructor.const && 'const', constructor.factory && 'factory'].filter(Boolean),
    };
    const key = shape(constructor.params);
    if (params.length > 0 && shapes.has(key)) return { ...base, sameAs: shapes.get(key) };
    shapes.set(key, { href: `#${encodeURIComponent(anchorOf(constructor.id))}`, title: base.title });
    if (params.length === 0) return base;
    const news = params.filter((param) => param.doc && !explained.has(param.from));
    if (index === 0 ? params.some((param) => param.doc) : news.length * 2 >= params.length) {
      return { ...base, params: params.map((param) => paramEntry(param, constructor.doc)) };
    }
    const entries = news.map((param) => paramEntry(param, constructor.doc));
    return {
      ...base,
      params: entries,
      signature: callHtml({
        head: `${constructor.const ? '<i>const </i>' : ''}${titleOf(constructor).slice(0, -2)}`,
        params: constructor.params,
        own: symbol.id,
        broken: inlineText(constructor.signature).includes('\n'),
        linkOf: (param) =>
          param.from && explained.has(param.from) ? `#${encodeURIComponent(explained.get(param.from))}` : undefined,
      }),
    };
  });

  const members = symbol.members.filter((member) => !absorbed.has(member.id));
  const regular = members.filter((member) => !isBoilerplate(member));
  const entryOf = (member) => ({
    name: member.name,
    id: claim(member.name) ?? claim(`${member.name}-property`),
    type: member.returns,
    value: member.value,
    words: [
      member.kind === 'setter' && 'write only',
      (member.setter || (member.kind === 'field' && !member.modifiers.some((word) => ['final', 'const'].includes(word)))) &&
        'read and write',
      member.modifiers.includes('late') && 'late',
      member.modifiers.includes('abstract') && 'abstract',
      member.annotations?.includes('protected') && 'protected',
    ].filter(Boolean),
    deprecated: member.deprecated,
    doc: member.doc,
    source: member.source,
  });
  const methodOf = (member) => {
    const documented = (member.params ?? []).filter(
      (param) => param.doc && !explained.has(param.from) && !fields.has(param.from),
    );
    const own = (member.params ?? []).filter((param) => fields.has(param.from));
    const listed = documented.length * 2 >= (member.params?.length ?? 0) && inlineText(member.signature).includes('\n');
    const signature = inlineHtml(listed ? headOf(member) : member.signature, symbol.id);
    return {
      title: member.kind === 'operator' ? member.name : `${member.name}()`,
      anchor: claim(member.name) ?? claim(`${member.name}-method`),
      entry: member,
      words: [
        member.modifiers.includes('abstract') && 'abstract',
        member.annotations?.includes('protected') && 'protected',
        member.annotations?.includes('mustCallSuper') && 'must call super',
      ].filter(Boolean),
      signature,
      folded: own.length > 6 && documented.length === 0 ? `${member.params.length} parameters, named after the properties` : undefined,
      params: (listed ? member.params : documented).map((param) => ({ ...paramEntry(param, member.doc), source: undefined })),
    };
  };

  const pickMembers = (test, map) => regular.filter(test).map(map);
  const statics = pickMembers((member) => member.static && !isField(member), methodOf);
  const constants = pickMembers((member) => member.static && isField(member), entryOf);
  const properties = pickMembers((member) => !member.static && isField(member), entryOf);
  const methods = pickMembers((member) => !member.static && member.kind === 'method', methodOf);
  const operators = pickMembers((member) => !member.static && member.kind === 'operator', methodOf);
  const overrides = members.filter(isBoilerplate);
  for (const member of overrides) claim(member.name);

  const { symbols } = api();
  const subtypes = symbol.subtypes
    .map((id) => symbols[id])
    .sort((a, b) => a.source.path.localeCompare(b.source.path) || a.source.line - b.source.line);

  const own = symbol.params ?? [];
  const listed = own.some((param) => param.doc) || (own.length > 4 && own.some((param) => param.mention));
  const params = listed ? own.map((param) => paramEntry(param, symbol.doc)).map((entry) => ({ ...entry, id: entry.id ?? claim(entry.name) })) : [];

  return {
    subtypes,
    values: (symbol.values ?? []).map((value) => ({
      name: value.name,
      id: claim(value.name),
      value: value.value,
      deprecated: value.deprecated,
      doc: value.doc,
      source: value.source,
    })),
    constructors,
    absorbed: absorbed.size,
    params,
    statics,
    constants,
    properties,
    methods,
    operators,
    overrides,
    inherited: symbol.inherited,
  };
}

/** The table of contents of a planned page. */
export function headingsOf(symbol, plan) {
  const headings = [];
  const section = (text, slug, entries) => {
    if (entries.length === 0) return;
    headings.push({ depth: 2, slug, text });
    for (const [title, anchor] of entries) {
      if (anchor) headings.push({ depth: 3, slug: encodeURIComponent(anchor), text: breakable(title) });
    }
  };
  const callables = (list) => list.map((entry) => [entry.short ?? entry.title, entry.anchor]);
  const entries = (list) => list.map((entry) => [entry.name, entry.id]);
  if (plan.subtypes.length > 0) headings.push({ depth: 2, slug: 'subtypes', text: 'Subtypes' });
  section('Values', 'values', entries(plan.values));
  section('Parameters', 'parameters', entries(plan.params));
  const [first, ...others] = plan.constructors;
  section('Constructors', 'constructors', [
    ...callables(plan.constructors),
    ...(others.length === 0 && plan.properties.length === 0 ? entries(first?.params ?? []) : []),
  ]);
  section('Static methods', 'static-methods', callables(plan.statics));
  section('Constants', 'constants', entries(plan.constants));
  section('Properties', 'properties', entries(plan.properties));
  section('Methods', 'methods', callables(plan.methods));
  section('Operators', 'operators', callables(plan.operators));
  if (plan.inherited.length > 0 || plan.overrides.length > 0) headings.push({ depth: 2, slug: 'inherited', text: 'Inherited' });
  return headings;
}

