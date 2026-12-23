import { glassPlan } from '../../../glass-webgl/dist/liquid-glass.js';

type Brightness = 'light' | 'dark';

export const start: { side: number; brightness: string } = { side: 108, brightness: 'light' };

const ratio = 3;

/** What the renderer resolves regular glass of a shorter side to, in points and shares of one. */
function lookAt(side: number, brightness: Brightness) {
  const plan = glassPlan({
    settings: { kind: 'regular' },
    theme: { brightness, sliderPosition: 0 },
    shapes: [{ x: 20, y: 60, width: 360, height: side, shape: 'superellipse', radius: 22 }],
    view: { width: 402, height: 874, devicePixelRatio: ratio },
  })!;
  const recipe = plan.uniforms.uRecipes!;
  const copy = plan.uniforms.uCopy!;
  const shadow = plan.shadows[0];
  const [black, white, rollOff] = [recipe[0]!, recipe[1]!, recipe[3]!];
  return {
    middle: copy[11]! / ratio,
    rim: copy[12]! / ratio,
    white: Math.min(black + (white - black) * (1 - rollOff), 1),
    veil: Math.abs(recipe[11]!),
    shadow: shadow ? shadow.color[3] : 0,
  };
}

const points = (value: number) => `${value.toFixed(1)} pt`;
const percent = (value: number) => `${Math.round(value * 100)} %`;

export function draw({ side, brightness }: typeof start): string {
  const look = lookAt(side, brightness as Brightness);
  const rows = [
    ['blur in the middle', look.middle / 10, points(look.middle)],
    ['blur 1 pt in from the rim', look.rim / 10, points(look.rim)],
    ['veil', look.veil, percent(look.veil)],
    ['white comes out as', look.white, percent(look.white)],
    ['shadow it casts', look.shadow, percent(look.shadow)],
  ] as const;
  const top = 150 - side * 0.65;
  return `
    <rect x="1" y="${top}" width="238" height="${side * 1.3}" rx="${Math.min(side * 0.65, 44)}" fill="var(--edge-wash)" stroke="var(--edge)" stroke-width="2" />
    <text class="strong" x="119" y="156" text-anchor="middle">${side} pt</text>
    ${rows
      .map(
        ([name, share, value], row) => `
      <text x="296" y="${24 + row * 58}">${name}</text>
      <text class="strong" x="640" y="${24 + row * 58}" text-anchor="end">${value}</text>
      <rect x="296" y="${34 + row * 58}" width="344" height="7" rx="3.5" fill="var(--pane-2)" />
      <rect x="296" y="${34 + row * 58}" width="${(344 * Math.min(share, 1)).toFixed(1)}" height="7" rx="3.5" fill="var(--edge)" />`,
      )
      .join('')}`;
}
