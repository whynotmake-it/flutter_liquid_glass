import { curve } from './field.ts';
import { springAt } from './spring.ts';

export const start = { touch: 6 };

const spring = { duration: 0.2, bounce: 0 };
const period = 1000 / 120;
const delivery = 15;
const x = (ms: number) => 30 + ms * 4.8;
const y = (place: number) => 214 - place * 150;

export function draw({ touch }: typeof start): string {
  const heard = touch + delivery;
  const first = Math.ceil(heard / period) * period;
  const from = (at: number) => (ms: number) => (ms < at ? 0 : springAt((ms - at) / 1000, spring, 0, 1)[0]);
  const frames = Array.from({ length: 15 }, (_, i) => i * period);
  const dots = (at: number, color: string) =>
    frames
      .filter((ms) => ms >= first)
      .map((ms) => `<circle cx="${x(ms)}" cy="${y(from(at)(ms))}" r="4.5" fill="var(${color})" />`)
      .join('');
  const shown = from(touch)(first);
  return `
    ${frames.map((ms) => `<path d="M${x(ms)} 44V222" stroke="var(--line)" stroke-width="${Math.abs(ms - first) < 1e-6 ? 3 : 1.5}" />`).join('')}
    <path d="${curve(from(touch), touch, 125, x, y)}" fill="none" stroke="var(--edge)" stroke-width="2.5" />
    <path d="${curve(from(first), first, 125, x, y)}" fill="none" stroke="var(--amber)" stroke-width="2.5" />
    ${dots(touch, '--edge')}${dots(first, '--amber')}
    <path d="M${x(touch)} 214V242M${x(heard)} 214V242M${x(touch)} 235H${x(heard)}" stroke="var(--red)" stroke-width="2.5" />
    <text x="${x(touch) - 4}" y="262">touched</text>
    <text x="${x(heard) + 14}" y="242">${delivery} ms later the app hears of it</text>
    <text class="strong" x="${x(first)}" y="32">in the first frame, ${Math.round(shown * 100)} % of the way</text>`;
}
