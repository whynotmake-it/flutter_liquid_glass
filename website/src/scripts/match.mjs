const isUpper = (char) => char >= 'A' && char <= 'Z';
const isDigit = (char) => char >= '0' && char <= '9';

const known = new Map();

/** Where the words of a camel-case name start. */
export function humps(name) {
  const held = known.get(name);
  if (held) return held;
  const starts = [];
  for (let index = 0; index < name.length; index++) {
    const char = name[index];
    const before = name[index - 1];
    if (
      index === 0 ||
      (isUpper(char) && (!isUpper(before) || (name[index + 1] && !isUpper(name[index + 1]) && !isDigit(name[index + 1])))) ||
      (isDigit(char) && !isDigit(before)) ||
      (before && !/[A-Za-z0-9]/.test(before))
    ) {
      starts.push(index);
    }
  }
  known.set(name, starts);
  return starts;
}

const prefixes = /^(Raw|Render)?(LiquidGlass|Glass|Liquid|Motion)?(?=[A-Z])|^show(Glass)?(?=[A-Z])/;
const range = (from, length) => Array.from({ length }, (_, index) => from + index);

function hump(token, name, lower, starts) {
  let open = 0;
  for (const letter of lower) if (letter === token[open]) open++;
  if (open < token.length) return null;
  const failed = new Set();
  const seek = (at, from) => {
    if (at === token.length) return [];
    if (failed.has(at * 256 + from)) return null;
    if (from < name.length && from > 0 && lower[from] === token[at]) {
      const rest = seek(at + 1, from + 1);
      if (rest) return [from, ...rest];
    }
    for (const start of starts) {
      if (start < from || lower[start] !== token[at]) continue;
      if (start === from && from > 0) continue;
      const rest = seek(at + 1, start + 1);
      if (rest) return [start, ...rest];
    }
    failed.add(at * 256 + from);
    return null;
  };
  return seek(0, 0);
}

/** How well `token` (lower case) names `name`: a score and the matched places, or null. */
export function matchName(token, name) {
  const lower = name.toLowerCase();
  if (lower === token) return { score: 1000, at: range(0, name.length) };
  const skip = prefixes.exec(name)?.[0].length ?? 0;
  if (skip > 0 && lower.slice(skip) === token) return { score: 940, at: range(skip, token.length) };
  const length = name.length;
  if (lower.startsWith(token)) return { score: 760 - length, at: range(0, token.length) };
  if (skip > 0 && lower.startsWith(token, skip)) return { score: 740 - length, at: range(skip, token.length) };
  const starts = humps(name);
  const start = starts.find((index) => lower.startsWith(token, index));
  if (start !== undefined) return { score: 600 - length - start, at: range(start, token.length) };
  if (token.length > 1) {
    const at = hump(token, name, lower, starts);
    if (at) {
      const gaps = at.filter((place, index) => index > 0 && place !== at[index - 1] + 1).length;
      const passed = starts.filter((place) => place < at.at(-1) && !at.includes(place)).length;
      return { score: 520 - length - gaps * 12 - passed * 45 - (at[0] === 0 ? 0 : 60), at };
    }
  }
  if (token.length > 2) {
    const inside = lower.indexOf(token);
    if (inside >= 0) return { score: 320 - length - inside, at: range(inside, token.length) };
  }
  return null;
}

function matchAll(tokens, name) {
  let score = 0;
  const at = new Set();
  for (const token of tokens) {
    const found = matchName(token, name);
    if (!found) return null;
    score += found.score;
    for (const place of found.at) at.add(place);
  }
  return { score: score / tokens.length, at: [...at].sort((a, b) => a - b) };
}

const plainWords = (text) => text.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();

/**
 * How well `query` names one of `phrases`, a page's other names: 3 where it is
 * one, 2 where one starts with it, 1 where each of its words starts a word of
 * one, 0 where it names none.
 */
export function matchPhrases(query, phrases) {
  const words = plainWords(query).split(' ');
  const whole = words.join('');
  if (whole.length < 3) return 0;
  return phrases.reduce((best, phrase) => {
    const parts = plainWords(phrase).split(' ');
    const name = parts.join('');
    if (name === whole) return 3;
    if (name.startsWith(whole)) return Math.max(best, 2);
    const each = words.length > 1 && words.every((word) => parts.some((part) => part.startsWith(word)));
    return each ? Math.max(best, 1) : best;
  }, 0);
}

const boosts = { widget: 40, function: 30, style: 10, 'motion law': -30, law: -30, 'render object': -40, layer: -40, state: -40 };

/**
 * The names of `entries` that `query` means, best first. An entry is
 * `{ name, kind, summary, members }`; a result has the entry, the member it
 * is about, if one, and the places of the name to mark.
 */
export function searchNames(query, entries, limit = 8) {
  const dotted = query.trim().includes('.') && !/\s/.test(query.trim());
  const tokens = query.toLowerCase().split(/[\s.()<>]+/).filter(Boolean);
  if (tokens.length === 0) return [];
  const results = [];
  for (const entry of entries) {
    const boost = (boosts[entry.kind] ?? 0) - (/^(Raw|Render)/.test(entry.name) ? 45 : 0);
    const whole = dotted ? null : matchAll(tokens, entry.name);
    if (whole) {
      results.push({ entry, score: whole.score + boost + (tokens.length > 1 ? 130 : 0), at: whole.at });
      if (tokens.length === 1) continue;
    }
    if (tokens.length > 1 || dotted) {
      const split = tokens.length > 1 ? tokens.length - 1 : 1;
      const owner = matchAll(tokens.slice(0, split), entry.name);
      if (owner) {
        for (const member of entry.members) {
          const found = split < tokens.length ? matchName(tokens.at(-1), member) : { score: 400, at: [] };
          if (!found) continue;
          const score = owner.score * 0.6 + found.score * 0.4 + boost - 30;
          results.push({ entry, member, score, at: owner.at, memberAt: found.at });
        }
      }
    } else if (tokens[0].length > 2) {
      for (const member of entry.members) {
        const found = matchName(tokens[0], member);
        if (!found || found.score < 560) continue;
        results.push({ entry, member, score: found.score - 440 + boost, at: [], memberAt: found.at });
      }
    }
    if (!whole && tokens.every((token) => token.length > 2 && entry.summary.toLowerCase().includes(token))) {
      results.push({ entry, score: 90 + boost - entry.name.length / 4, at: [] });
    }
  }
  results.sort((a, b) => b.score - a.score || a.entry.name.length - b.entry.name.length || a.entry.name.localeCompare(b.entry.name));
  const seen = new Set();
  const perOwner = new Map();
  const perMember = new Map();
  const out = [];
  for (const result of results) {
    const key = `${result.entry.package}/${result.entry.name}#${result.member ?? ''}`;
    const count = perOwner.get(result.entry) ?? 0;
    const alike = perMember.get(result.member) ?? 0;
    if (seen.has(key) || (result.member && (count >= 5 || alike >= 4))) continue;
    seen.add(key);
    perOwner.set(result.entry, count + 1);
    perMember.set(result.member, alike + 1);
    out.push(result);
    if (out.length === limit) break;
  }
  return out;
}
