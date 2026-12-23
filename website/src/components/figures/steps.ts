import { curve } from './field.ts';
import { springAt } from './spring.ts';

export const start: { rate: string } = { rate: '30' };

const spring = { duration: 0.5, bounce: 0.3 };
const slide = 300;
const x = (t: number) => 44 + t * 590;
const y = (place: number) => 262 - place * 200;

export function draw({ rate }: typeof start): string {
  const step = 1 / +rate;
  const omega = (2 * Math.PI) / spring.duration;
  const [stiffness, damping] = [omega * omega, 2 * (1 - spring.bounce) * omega];
  let [place, speed, apart] = [0, 0, 0];
  const points: [number, number][] = [[0, 0]];
  for (let i = 1; i * step <= 1.0001; i++) {
    speed += (stiffness * (1 - place) - damping * speed) * step;
    place += speed * step;
    points.push([i * step, place]);
    apart = Math.max(apart, Math.abs(place - springAt(i * step, spring, 0, 1)[0]));
  }
  return `
    <path d="${curve((t) => springAt(t, spring, 0, 1)[0], 0, 1, x, y)}" fill="none" stroke="var(--edge)" stroke-width="3" />
    <path d="M${points.map(([t, at]) => `${x(t).toFixed(1)} ${y(at).toFixed(1)}`).join('L')}" fill="none" stroke="var(--amber)" stroke-width="2" />
    ${points.map(([t, at]) => `<circle cx="${x(t).toFixed(1)}" cy="${y(at).toFixed(1)}" r="${+rate > 60 ? 2.4 : 4}" fill="var(--amber)" />`).join('')}
    ${points.map(([t]) => `<circle cx="${x(t).toFixed(1)}" cy="${y(springAt(t, spring, 0, 1)[0]).toFixed(1)}" r="${+rate > 60 ? 2.4 : 4}" fill="var(--edge)" />`).join('')}
    <text class="strong" x="634" y="200" text-anchor="end">Over a slide of ${slide} points</text>
    <text x="634" y="226" text-anchor="end">up to ${(apart * slide).toFixed(apart * slide < 10 ? 1 : 0)} points apart</text>`;
}
