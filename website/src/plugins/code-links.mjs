import { createHash } from 'node:crypto';
import { definePlugin, ExpressiveCodeAnnotation } from '@expressive-code/core';
import { h } from '@expressive-code/core/hast';
import { href, repoUrl } from '../site.mjs';
import { apiPath, samples } from '../lib/data.mjs';

class LinkAnnotation extends ExpressiveCodeAnnotation {
  constructor({ inlineRange, target, hover }) {
    super({ inlineRange, renderPhase: 'latest' });
    this.name = 'API link';
    this.target = target;
    this.hover = hover;
  }

  render({ nodesToTransform }) {
    return nodesToTransform.map((node) => {
      if (!this.target) return h('span.code-type', { title: this.hover }, node);
      const outside = this.target.startsWith('http') ? this.target : repoUrl(this.target);
      if (outside) return h('a.code-link', { href: outside, tabindex: '-1' }, node);
      return h('a.code-link', { href: href(apiPath(this.target)), 'data-api': this.target, tabindex: '-1' }, node);
    });
  }
}

export const sampleHash = (text) => createHash('sha1').update(text.replace(/\n$/, '')).digest('hex');

/** Links every identifier the analyzer resolved in a Dart block to its API page. */
export function codeLinks() {
  return definePlugin({
    name: 'API links',
    baseStyles: `
      .ec-line a.code-link { color: inherit; text-decoration: none; }
      .ec-line a.code-link:hover, .ec-line a.code-link:focus-visible {
        text-decoration: underline; text-underline-offset: 0.2em; text-decoration-thickness: 1px;
      }
    `,
    hooks: {
      annotateCode: ({ codeBlock }) => {
        if (codeBlock.language !== 'dart') return;
        const sample = lookup(codeBlock);
        if (!sample) return;
        const lines = codeBlock.getLines();
        let start = 0;
        const offsets = lines.map((line) => {
          const at = start;
          start += line.text.length + 1;
          return at;
        });
        let lineIndex = 0;
        for (const [from, to, target, hover] of [...sample.links].sort((a, b) => a[0] - b[0])) {
          while (lineIndex + 1 < offsets.length && offsets[lineIndex + 1] <= from) lineIndex++;
          const line = lines[lineIndex];
          if (!line) break;
          const columnStart = from - offsets[lineIndex];
          const columnEnd = to - offsets[lineIndex];
          if (columnEnd > line.text.length || columnEnd <= columnStart) continue;
          if (!target && !hover) continue;
          line.addAnnotation(new LinkAnnotation({ inlineRange: { columnStart, columnEnd }, target, hover }));
        }
      },
    },
  });
}

function lookup(codeBlock) {
  const all = samples();
  const text = codeBlock.code.replace(/\n$/, '');
  const hash = sampleHash(text);
  if (all.fences[hash]) return all.fences[hash];
  return byText(all).get(text);
}

let indexed;
function byText(all) {
  if (indexed?.source === all) return indexed.map;
  const map = new Map();
  const add = (sample) => sample && map.set(sample.text, sample);
  for (const demo of Object.values(all.demos)) {
    add(demo.code);
    add(demo.full);
    for (const region of Object.values(demo.regions ?? {})) add(region);
  }
  for (const source of Object.values(all.sources)) add(source);
  indexed = { source: all, map };
  return map;
}
