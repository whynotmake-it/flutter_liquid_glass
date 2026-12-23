export const start = { count: 3 };

const [w, h] = [58, 120];
const spots = [
  [6, 100, 46, 14],
  [38, 6, 14, 14],
  [6, 6, 14, 14],
  [10, 78, 38, 10],
  [38, 54, 14, 14],
  [6, 38, 24, 12],
] as const;

const lines = Array.from({ length: 9 }, (_, i) => `M8 ${26 + i * 8}h${[34, 42, 26, 40, 36, 42, 20, 38, 30][i]}`).join('');

function screen(x: number, y: number, glass: number, color: string, fresh: number | null) {
  return `<g transform="translate(${x} ${y})">
    <rect width="${w}" height="${h}" rx="8" fill="var(--pane)" stroke="var(${color})" stroke-width="2.5" />
    <path d="${lines}" stroke="var(--line-strong)" stroke-width="3" />
    ${spots
      .slice(0, glass)
      .map(([gx, gy, gw, gh], i) => `<rect x="${gx}" y="${gy}" width="${gw}" height="${gh}" rx="${Math.min(gh / 2, 7)}" fill="${i === fresh ? 'var(--edge)' : 'var(--edge-wash)'}" stroke="var(--edge)" stroke-width="1.5" />`)
      .join('')}
  </g>`;
}

export function draw({ count }: typeof start): string {
  const step = w + 14;
  const apart = Array.from({ length: count + 1 }, (_, i) => screen(2 + i * step, 34, i, '--red', i - 1)).join('');
  const last = screen(2 + (count + 1) * step, 34, count, '--ink', null);
  const copies = spots
    .slice(0, count)
    .map(([, , gw], i) => {
      const [x, y, width] = [2 + (i % 3) * 62, 212 + Math.floor(i / 3) * 34, Math.max(gw, 24)];
      return `<rect x="${x}" y="${y}" width="${width}" height="22" rx="3" fill="var(--pane)" stroke="var(--blue)" stroke-width="2.5" /><path d="M${x + 6} ${y + 8}h${width - 12}M${x + 6} ${y + 14}h${width * 0.4}" stroke="var(--line-strong)" stroke-width="2.5" />`;
    })
    .join('');
  return `
    <text class="strong" x="0" y="18">Reading the backdrop: ${count + 2} passes over the whole screen</text>
    ${apart}${last}
    <text class="strong" x="0" y="196">Reading copies: 1, after a few small ones</text>
    ${copies}
    ${screen(2 + 3 * step, 212, count, '--ink', null)}`;
}
