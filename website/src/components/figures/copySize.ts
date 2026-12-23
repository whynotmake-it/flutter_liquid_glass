import { glassPlan } from '../../../glass-webgl/dist/liquid-glass.js';

export const start: { side: number; glass: string } = { side: 340, glass: 'regular' };

const view = { width: 402, height: 874, devicePixelRatio: 3 };
const scale = 0.17;
const thousands = (value: number) => (value >= 1e6 ? `${(value / 1e6).toFixed(2)} million` : `${Math.round(value / 1000)} thousand`);

export function draw({ side, glass }: typeof start): string {
  const plan = glassPlan({
    settings: { kind: glass === 'clear' ? 'clear' : 'regular' },
    theme: { brightness: 'light', sliderPosition: 0, reduceTransparency: glass === 'reduced' },
    shapes: [{ x: 16, y: 60, width: 370, height: side, shape: 'superellipse', radius: Math.min(side / 2, 38) }],
    view,
  })!;
  const [, , width, height] = plan.rect;
  const { copy } = plan;
  const drawn = copy.textureWidth * copy.textureHeight;
  const levels = copy.textureHeight > copy.height ? (copy.height + 2) * scale : 0;
  const right = 330;
  return `
    <text class="strong" x="0" y="18">The glass on the screen</text>
    <text x="0" y="42">${thousands(width * height)} pixels</text>
    <rect x="1" y="62" width="${width * scale}" height="${height * scale}" rx="${Math.min(side / 2, 38) * 3 * scale}" fill="var(--edge-wash)" stroke="var(--edge)" stroke-width="2" />
    <text class="strong" x="${right}" y="18">What it reads</text>
    <text x="${right}" y="42">${thousands(drawn)} pixels</text>
    <rect x="${right + 1}" y="62" width="${copy.width * scale}" height="${copy.height * scale}" fill="var(--blue-wash)" stroke="var(--blue)" stroke-width="2" />
    ${levels ? `<rect x="${right + 1}" y="${62 + levels}" width="${copy.textureWidth * scale}" height="${(copy.textureHeight - copy.height) * scale}" fill="var(--pane-2)" stroke="var(--line-strong)" stroke-width="1.5" />` : ''}
    ${copy.share > 1 ? `<text x="${right + copy.textureWidth * scale + 16}" y="82">1 for ${copy.share} x ${copy.share} pixels</text>` : ''}
    ${levels ? `<text x="${right + copy.textureWidth * scale + 16}" y="${Math.max(82 + 28, 62 + levels + 18)}">and its blur levels</text>` : ''}`;
}
