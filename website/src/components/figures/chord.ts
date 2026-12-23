import { glassPlan } from '../../../glass-webgl/dist/liquid-glass.js';
import { curve } from './field.ts';

export const start: { slider: number; look: string } = { slider: 0, look: 'dark' };

const x = (value: number) => 56 + value * 300;
const y = (value: number) => 318 - value * 290;
const samples = 17;
const within = (value: number) => Math.min(Math.max(value, 0), 1);

/** The luma a grey has on the face, its bleed included, as fakeGlassFaceMatrix samples it. */
function face(look: string, sliderPosition: number) {
  const plan = glassPlan({
    settings: { kind: 'regular' },
    theme: { brightness: look === 'light' ? 'light' : 'dark', sliderPosition },
    shapes: [{ x: 20, y: 60, width: 300, height: 200, shape: 'superellipse', radius: 40 }],
    view: { width: 402, height: 874, devicePixelRatio: 3 },
  });
  const [black = 0, white = 1, , rollOff = 0, fill = 0, , , cover = 0, veilBlack = 0, veilWhite = 1, , veil = 0] = plan?.uniforms.uRecipes ?? [];
  return (grey: number) => {
    const level = (black + (white - black) * within(1 - grey * rollOff) * grey) * (1 - cover) + fill;
    const weight = Math.abs(veil) * (veil < 0 ? within(level) : 1 - within(level)) ** 4;
    return level * (1 - weight) + (veilBlack + (veilWhite - veilBlack) * grey) * weight;
  };
}

function chord(of: (value: number) => number) {
  const greys = Array.from({ length: samples }, (_, i) => i / (samples - 1));
  const mean = greys.reduce((sum, grey) => sum + of(grey), 0) / samples;
  const slope = greys.reduce((sum, grey) => sum + (grey - 0.5) * (of(grey) - mean), 0) / greys.reduce((sum, grey) => sum + (grey - 0.5) ** 2, 0);
  return (grey: number) => mean + slope * (grey - 0.5);
}

export function draw({ slider, look }: typeof start): string {
  const full = face(look, slider);
  const line = chord(full);
  const shown = (of: (value: number) => number) => (grey: number) => within(of(grey));
  let [at, gap] = [0, 0];
  for (let grey = 0; grey <= 1; grey += 1 / 255) {
    const off = Math.abs(within(full(grey)) - within(line(grey)));
    if (off > gap) [at, gap] = [grey, off];
  }
  const ramp = (of: (value: number) => number, top: number) =>
    Array.from({ length: 24 }, (_, i) => {
      const level = Math.round(within(of(i / 23)) * 255);
      return `<rect x="${392 + i * 10.4}" y="${top}" width="10.9" height="34" fill="rgb(${level} ${level} ${level})" />`;
    }).join('');
  return `
    <path d="${curve(shown(full), 0, 1, x, y, 60)}" fill="none" stroke="var(--edge)" stroke-width="3" />
    <path d="${curve(shown(line), 0, 1, x, y, 60)}" fill="none" stroke="var(--amber)" stroke-width="3" />
    <path d="M${x(at)} ${y(within(full(at)))}V${y(within(line(at)))}" stroke="var(--red)" stroke-width="4" />
    <text class="strong" x="392" y="66">Full glass, a curve</text>
    <path d="M592 61h50" stroke="var(--edge)" stroke-width="3" />${ramp(full, 78)}
    <text class="strong" x="392" y="152">Fake glass, a line</text>
    <path d="M592 147h50" stroke="var(--amber)" stroke-width="3" />${ramp(line, 164)}
    <text class="strong" x="392" y="238">Farthest apart</text>
    <path d="M592 233h50" stroke="var(--red)" stroke-width="4" />
    <text x="392" y="264">${Math.round(gap * 255)} of 255 levels</text>`;
}
