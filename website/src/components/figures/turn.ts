import { curve } from './field.ts';
import { springAt } from './spring.ts';

export const start = { mx: 158, my: 210, bounce: 0.15 };

const duration = 0.5;
const [left, top, right, bottom] = [44, 50, 634, 250];
const x = (t: number) => left + (t * (right - left)) / 1.2;
const y = (place: number) => bottom - place * (bottom - top);

export function draw({ mx, my, bounce }: typeof start): string {
  const spring = { duration, bounce };
  const moment = ((mx - left) / (right - left)) * 1.2;
  const target = (bottom - my) / (bottom - top);
  const [place, speed] = springAt(moment, spring, 0, 1);
  const first = (t: number) => springAt(t, spring, 0, 1)[0];
  const then = (t: number) => springAt(t - moment, spring, place, target, speed)[0];
  const reach = 0.11;
  const [tx, ty] = [x(moment + reach) - x(moment), y(place + speed * reach) - y(place)];
  const angle = (Math.atan2(ty, tx) * 180) / Math.PI;
  const length = Math.min(Math.hypot(tx, ty), 90);
  return `
    <path d="M${mx} ${top - 22}V${bottom}" stroke="var(--line-strong)" stroke-width="1.5" stroke-dasharray="4 5" />
    <path d="M${mx} ${my}H${right}" stroke="var(--blue)" stroke-width="1.5" />
    <path d="${curve(first, moment, 1.2, x, y)}" fill="none" stroke="var(--line-strong)" stroke-width="2.5" stroke-dasharray="6 6" />
    <path d="${curve(first, 0, moment, x, y)}" fill="none" stroke="var(--edge)" stroke-width="3.5" />
    <path d="${curve(then, moment, 1.2, x, y)}" fill="none" stroke="var(--blue)" stroke-width="3.5" />
    <g transform="translate(${x(moment)} ${y(place)}) rotate(${angle})" stroke="var(--amber)" stroke-width="3" fill="none"><path d="M0 0h${length}m-9 -6l9 6l-9 6" /></g>
    <circle cx="${x(moment)}" cy="${y(place)}" r="6" fill="var(--amber)" />
    <text class="strong" x="${left}" y="296">At the turn</text>
    <text x="${left + 150}" y="296">place ${place.toFixed(2)}</text>
    <text x="${left + 300}" y="296">speed ${speed.toFixed(1)} a second</text>`;
}
