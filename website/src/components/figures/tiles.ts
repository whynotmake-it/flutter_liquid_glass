import { contour, fuse, slab } from './field.ts';
import type { Field } from './field.ts';

type Run = { x: number; y: number; w: number };

const tile = 16;
const width = 544;
const height = 208;
const bend = 26;

export const start = { x: 376, y: 104 };

function sort(field: Field) {
  const half = (tile / 2) * Math.SQRT2;
  const runs: Run[] = [];
  let [outside, deep, ring] = ['', '', 0];
  for (let y = 0; y < height; y += tile) {
    let run: Run | undefined;
    for (let x = 0; x < width; x += tile) {
      const distance = field(x + tile / 2, y + tile / 2);
      if (distance > half + 2 || distance < -bend - half) {
        run = undefined;
        const square = `M${x} ${y}h16v16h-16z`;
        if (distance > 0) outside += square;
        else deep += square;
        continue;
      }
      ring++;
      if (run) run.w += tile;
      else runs.push((run = { x, y, w: tile }));
    }
  }
  return { outside, deep, ring, runs };
}

function pack(runs: Run[], gap: number) {
  let [x, y] = [0, 0];
  return [...runs]
    .sort((a, b) => b.w - a.w)
    .map((run) => {
      if (x + run.w > width) [x, y] = [0, y + tile + gap];
      const at = { ...run, atX: x, atY: y };
      x += run.w + gap;
      return at;
    });
}

export function draw({ x, y }: typeof start): string {
  const field = fuse([slab(170, 104, 260, 128, 60), slab(x, y, 132, 132, 66)], 56);
  const outline = contour(field, width + 16, height + 16, 4);
  const { outside, deep, ring, runs } = sort(field);
  const all = (width * height) / tile ** 2;
  return `
    <path d="${outside}" fill="none" stroke="var(--line)" />
    <path d="${deep}" fill="var(--pane-2)" stroke="var(--line)" />
    <path d="${runs.map((run) => `M${run.x} ${run.y}h${run.w}v16h-${run.w}z`).join('')}" fill="var(--edge-wash)" stroke="var(--edge)" stroke-width="0.75" />
    <svg width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" style="overflow: hidden"><path id="tile-outline" d="${outline}" fill="none" stroke="var(--ink)" stroke-width="2.5" /></svg>
    <text x="0" y="244"><tspan class="strong">${all} tiles.</tspan> Drawn: the ${ring} that lie near the outline</text>
    ${pack(runs, 4)
      .map(
        (run) => `<svg x="${run.atX}" y="${262 + run.atY}" width="${run.w}" height="16" viewBox="${run.x} ${run.y} ${run.w} 16" style="overflow: hidden">
      <rect x="${run.x}" y="${run.y}" width="${run.w}" height="16" fill="var(--edge-wash)" /><use href="#tile-outline" /></svg>`,
      )
      .join('')}`;
}
