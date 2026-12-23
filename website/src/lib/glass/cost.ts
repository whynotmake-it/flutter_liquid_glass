import type { GlassPlan } from '../../../glass-webgl/src/liquid-glass.js';
import type { LabLayer } from './lab.ts';

/** The display the lab counts for: an iPhone's three pixels to a point. */
export const countedRatio = 3;

const pixels = (value: number) =>
  value < 999_500 ? `${Math.round(value / 1000)} thousand` : `${(value / 1_000_000).toFixed(1)} million`;
const size = (width: number, height: number) => `<b>${Math.round(width)} x ${Math.round(height)} px</b>`;
const fractions: Record<number, string> = { 1: 'at full size', 2: 'at half size', 4: 'at a quarter of its size', 8: 'at an eighth of its size' };
const times = (value: number, one: string, many = `${one}s`) => `<b>${value}</b> ${value === 1 ? one : many}`;

export type LayerCost = { html: string; tip: string; passes: number; copied: number };

export function costOf(layer: LabLayer, plan: GlassPlan): LayerCost {
  const { copy, atlas, rect, shadows } = plan;
  const share = fractions[copy.share] ?? `at 1/${copy.share} of its size`;
  const sentences = [`Reads the page under it into a copy of ${size(copy.width, copy.height)}, ${share}.`];
  if (copy.passes.length) sentences.push(`Blurs that copy in ${times(copy.passes.length, 'pass', 'passes')}.`);
  if (atlas) {
    const outlines = atlas.shapes === 1 ? 'the outline' : `${times(atlas.shapes, 'outline')}`;
    sentences.push(`Draws ${outlines} into an atlas${atlas.shapes === 1 ? '' : ', again whenever they move against each other'}.`);
  } else {
    sentences.push('Needs no atlas: one outline is worked out while the glass is shaded.');
  }
  sentences.push(`Shades ${size(rect[2], rect[3])} of glass${shadows.length ? ` and casts ${times(shadows.length, 'shadow')}` : ''}.`);

  const glass = layer.shapes.reduce((sum, shape) => sum + shape.width * shape.height, 0) * countedRatio ** 2;
  const apart = layer.shapes.length > 1 && copy.box[2] * copy.box[3] > glass * 4;
  const tip = apart ? 'The copy spans the gap between its shapes. On layers of their own they would read fewer pixels, in more passes.' : '';
  return { html: sentences.join(' '), tip, passes: 1 + copy.passes.length + (atlas ? 1 : 0), copied: copy.textureWidth * copy.textureHeight };
}

export function totalOf(costs: LayerCost[]): string {
  const passes = costs.reduce((sum, cost) => sum + cost.passes, 0);
  const copied = costs.reduce((sum, cost) => sum + cost.copied, 0);
  return `${times(passes, 'pass', 'passes')} before the page's own, <b>${pixels(copied)}</b> pixels of copies`;
}
