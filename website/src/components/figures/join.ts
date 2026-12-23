import { contour, slab } from './field.ts';

export const start = { ax: 130, ay: 64, bx: 330, by: 64 };

type Box = { left: number; top: number; right: number; bottom: number };

const [width, height] = [120, 44];
const room = 25;
const ratio = 3;
const share = 2;
const passPixels = 345714;
const deadWeight = 3 / 7;

const around = (x: number, y: number, by: number): Box => ({ left: x - width / 2 - by, top: y - height / 2 - by, right: x + width / 2 + by, bottom: y + height / 2 + by });
const both = (a: Box, b: Box): Box => ({ left: Math.min(a.left, b.left), top: Math.min(a.top, b.top), right: Math.max(a.right, b.right), bottom: Math.max(a.bottom, b.bottom) });
const pixels = (box: Box, by = 1) => ((box.right - box.left) * (box.bottom - box.top) * ratio * ratio) / (by * by);
const thousands = (value: number) => `${Math.round(value / 1000)}`;

export function draw({ ax, ay, bx, by }: typeof start): string {
  const [a, b] = [around(ax, ay, room), around(bx, by, room)];
  const [drawnA, drawnB] = [around(ax, ay, 0), around(bx, by, 0)];
  const copied = pixels(both(a, b), share) - pixels(a, share) - pixels(b, share);
  const dead = deadWeight * Math.max(0, pixels(both(drawnA, drawnB)) - pixels(drawnA) - pixels(drawnB));
  const cost = Math.max(copied, 0) + dead;
  const shares = copied + dead < passPixels;
  const reads = shares ? [both(a, b)] : [a, b];
  const unit = 300 / passPixels;
  const end = Math.min(cost * unit, 640);
  const split = Math.min(Math.max(copied, 0) * unit, end);
  const pane = (x: number, y: number) => contour(slab(x, y, width, height, 22), 640, 300, 4);
  return `
    ${reads.map((box) => `<rect x="${box.left}" y="${box.top}" width="${box.right - box.left}" height="${box.bottom - box.top}" fill="var(--blue-wash)" stroke="var(--blue)" stroke-width="2" stroke-dasharray="6 5" />`).join('')}
    <path d="${pane(ax, ay)}${pane(bx, by)}" fill="var(--edge-wash)" stroke="var(--edge)" stroke-width="2.5" />
    <text class="strong" x="0" y="330">${shares ? 'One read for both' : 'A read for each'}</text>
    <rect x="0" y="344" width="640" height="12" fill="var(--pane-2)" />
    <rect x="0" y="344" width="${split}" height="12" fill="var(--blue)" />
    <rect x="${split}" y="344" width="${end - split}" height="12" fill="var(--amber)" />
    <path d="M300 336v28" stroke="var(--ink)" stroke-width="2.5" />
    <text x="308" y="384">${thousands(passPixels)}, one more read</text>
    <text x="0" y="384">${thousands(cost)} thousand pixels</text>`;
}
