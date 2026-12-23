import { glassPlan } from '../../../glass-webgl/dist/liquid-glass.js';
import { curve } from './field.ts';

export const start = { slider: 0 };
export const looks = [
  { name: 'light', color: '--amber', settings: { kind: 'regular' }, brightness: 'light' },
  { name: 'dark', color: '--blue', settings: { kind: 'regular' }, brightness: 'dark' },
  { name: 'clear', color: '--edge', settings: { kind: 'clear' }, brightness: 'light' },
] as const;

const x = (value: number) => 56 + value * 300;
const y = (value: number) => 318 - value * 290;

const clamp = (value: number) => Math.min(Math.max(value, 0), 1);

/** What the shader makes of a grey, from the values the renderer hands it (recipeFaceOf, applyBleed). */
function face(look: (typeof looks)[number], sliderPosition: number) {
  const plan = glassPlan({
    settings: look.settings,
    theme: { brightness: look.brightness, sliderPosition },
    shapes: [{ x: 20, y: 60, width: 300, height: 200, shape: 'superellipse', radius: 40 }],
    view: { width: 402, height: 874, devicePixelRatio: 3 },
  });
  const [black = 0, white = 1, , rollOff = 0, fill = 0, , , cover = 0, low = 0, high = 1, , veil = 0] =
    plan?.uniforms.uRecipes ?? [];
  return (grey: number) => {
    const kept = clamp(1 - grey * rollOff);
    const plain = (black + (white - black) * kept * grey) * (1 - cover) + fill;
    const weight = (veil < 0 ? clamp(plain) : 1 - clamp(plain)) ** 4 * Math.abs(veil);
    return clamp(plain + (low + (high - low) * grey - plain) * weight);
  };
}

export function draw({ slider }: typeof start): string {
  return looks
    .map((look, index) => {
      const out = face(look, slider);
      const ramp = Array.from({ length: 24 }, (_, i) => {
        const [seen, shown] = [i / 23, out(i / 23)].map((value) => Math.round(value * 255));
        const at = 392 + i * 10.4;
        return `<rect x="${at}" y="${52 + index * 100}" width="10.9" height="26" fill="rgb(${seen} ${seen} ${seen})" /><rect x="${at}" y="${78 + index * 100}" width="10.9" height="26" fill="rgb(${shown} ${shown} ${shown})" />`;
      }).join('');
      return `<path d="${curve(out, 0, 1, x, y, 60)}" fill="none" stroke="var(${look.color})" stroke-width="3" />
        <text class="strong" x="392" y="${42 + index * 100}">${look.name}</text>
        <path d="M${392 + 60} ${37 + index * 100}h34" stroke="var(${look.color})" stroke-width="3" />${ramp}<path d="M392 ${52 + index * 100}h249.7v52h-249.7z" fill="none" stroke="var(--line-strong)" />`;
    })
    .join('');
}
