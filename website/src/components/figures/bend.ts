export const start = { height: 20, amount: 60 };

const pane = 120;
const scale = 4;
const left = 80;
const x = (points: number) => left + points * scale;
const colors = ['--edge', '--amber', '--blue', '--red'];

/** Where the glass reads the backdrop at [at] points from its left edge. */
export function source(at: number, height: number, amount: number): number {
  const inward = Math.min(at, pane - at);
  if (inward < 0 || height <= 0) return at;
  const bevel = 1 - Math.min(inward / height, 1);
  const shift = amount * (1 - Math.sqrt(1 - bevel * bevel));
  return at < pane / 2 ? at + shift : at - shift;
}

const colorAt = (points: number) => {
  const band = Math.floor((points + 20) / 10);
  return band % 2 ? 'var(--pane-2)' : `var(${colors[(band / 2) % 4]})`;
};

function strip(y: number, from: (at: number) => number) {
  const step = 0.5;
  let bands = '';
  let begin = -20;
  let color = colorAt(from(begin + step / 2));
  for (let at = -20; at <= pane + 20; at += step) {
    const next = at + step > pane + 20 ? '' : colorAt(from(at + step / 2));
    if (next === color) continue;
    bands += `<rect x="${x(begin)}" y="${y}" width="${(at - begin) * scale + 0.3}" height="36" fill="${color}" />`;
    [begin, color] = [at, next];
  }
  return bands;
}

export function draw({ height, amount }: typeof start): string {
  const round = Math.max(height * scale, 0.1);
  const rays = Array.from({ length: 31 }, (_, i) => i * 4)
    .map((at) => `M${x(at)} 114L${x(source(at, height, amount)).toFixed(1)} 232`)
    .join('');
  return `
    <path d="M${left} 62A${round} 44 0 0 1 ${left + round} 18H${x(pane) - round}A${round} 44 0 0 1 ${x(pane)} 62Z" fill="var(--edge-wash)" stroke="var(--edge)" stroke-width="2" />
    ${strip(72, (at) => source(at, height, amount))}
    <path d="M${left} 72V108M${x(pane)} 72V108" stroke="var(--ink)" stroke-width="2" />
    <path d="${rays}" fill="none" stroke="var(--quiet)" stroke-width="1" />
    ${strip(238, (at) => at)}`;
}
