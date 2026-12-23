import { contour, outward, slab } from './field.ts';

const glass = slab(320, 150, 400, 190, 74);
export const start = { x: 454, y: 86 };
export const outline = contour(glass, 640, 300, 5);
export const levels = [-60, -40, -20, 20, 40].map((level) => contour(glass, 640, 300, 5, level));

export function draw({ x, y }: typeof start): string {
  const distance = glass(x, y);
  const [nx, ny] = outward(glass, x, y);
  const color = distance < 0 ? 'var(--edge)' : 'var(--amber)';
  const [edgeX, edgeY] = [x - nx * distance, y - ny * distance];
  const label = Math.abs(distance) < 0.5 ? 'on the edge' : `${Math.abs(distance).toFixed(0)} ${distance < 0 ? 'inside' : 'outside'}`;
  return `
    <circle cx="${x}" cy="${y}" r="${Math.abs(distance)}" fill="${color}" fill-opacity="0.14" stroke="${color}" stroke-width="1.5" />
    <path d="M${x} ${y}L${edgeX} ${edgeY}" stroke="${color}" stroke-width="2.5" />
    <text class="strong" x="320" y="${y < 150 ? 232 : 84}" text-anchor="middle">${label}</text>`;
}
