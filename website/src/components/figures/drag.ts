import { curve } from './field.ts';
import { springAt } from './spring.ts';

export const start = { out: 34, back: 34 };

const travel = 22;
const [rate, end] = [240, 1.6];
const [down, off, there, turn, home, up] = [0.1, 0.16, 0.45, 0.6, 0.85, 0.95];
const x = (t: number) => 74 + (t * 560) / end;
const y = (at: number) => 176 - at * 2.4;

/** The rubber band past an end, as RubberBand.apply. */
const band = (at: number) => {
  const past = at < 0 ? -at : Math.max(at - travel, 0);
  const shown = (1 - 1 / ((past * 0.54) / 12 + 1)) * 12;
  return at < 0 ? -shown : Math.min(at, travel) + shown;
};

type Course = { at: number; from: number; speed: number; to: number; duration: number };
const read = ({ at, from, speed, to, duration }: Course, t: number) => springAt(Math.max(t - at, 0), { duration, bounce: 0 }, from, to, speed);

/** A drag over a switch that is off, by the rules of SwitchMotion. */
function played(out: number, back: number) {
  const finger = (t: number) => {
    const ease = (from: number, to: number) => {
      const s = Math.min(Math.max((t - from) / (to - from), 0), 1);
      return s * s * (3 - 2 * s);
    };
    return out * ease(off, there) - back * ease(turn, home);
  };
  let thumb: Course = { at: 0, from: 0, speed: 0, to: 0, duration: 0.3 };
  let color: Course = { at: 0, from: 0, speed: 0, to: 0, duration: 0.4 };
  const send = (course: Course, t: number, to: number, duration: number): Course => {
    if (course.to === to) return course;
    const [from, speed] = read(course, t);
    return { at: t, from, speed, to, duration };
  };
  let [anchor, on, flipped, due] = [0, false, false, -1];
  const flips: { t: number; on: boolean }[] = [];
  const places: [number, number][] = [];
  const colors: [number, number][] = [];
  for (let i = 0; i <= end * rate; i++) {
    const t = i / rate;
    if (t >= down && t < up) {
      const at = finger(t);
      if ((on ? anchor - at : at - anchor) > 25) {
        [anchor, on, flipped, due] = [at, !on, true, t + 0.09];
        flips.push({ t, on });
      }
      if (Math.abs(at) > 5) thumb = send(thumb, t, band(at - 5 * Math.sign(at)), 0.3);
    }
    if (Math.abs(t - up) < 0.5 / rate) {
      if (!flipped) flips.push({ t, on: true });
      on = flipped ? on : true;
      thumb = send(thumb, t, on ? travel : 0, 0.3);
      color = send(color, t, +on, on ? 0.68 : 0.4);
      due = -1;
    }
    if (due >= 0 && t >= due) {
      color = send(color, t, +on, on ? 0.68 : 0.4);
      due = -1;
    }
    places.push([t, read(thumb, t)[0]]);
    colors.push([t, read(color, t)[0]]);
  }
  return { finger, places, colors, flips, on, flipped };
}

export function draw({ out, back }: typeof start): string {
  const { finger, places, colors, flips, on, flipped } = played(out, back);
  const strip = colors
    .filter((_, i) => i % 4 === 0)
    .map(([t, value]) => `<rect x="${x(t).toFixed(1)}" y="228" width="5.9" height="22" fill="var(--edge)" opacity="${Math.min(Math.max(value, 0), 1).toFixed(2)}" />`)
    .join('');
  return `
    <path d="M${x(up)} 24V256" stroke="var(--line-strong)" stroke-width="1.5" stroke-dasharray="4 5" />
    ${flips.map(({ t }) => `<path d="M${x(t)} 24V256" stroke="var(--amber)" stroke-width="2.5" />`).join('')}
    ${flips.map(({ t, on }) => `<text class="strong" x="${x(t) + 7}" y="38">${on ? 'on' : 'off'}</text>`).join('')}
    <path d="${curve(finger, down, up, x, y)}" fill="none" stroke="var(--ink)" stroke-width="2" stroke-dasharray="2 5" stroke-linecap="round" />
    <path d="M${places.map(([t, at]) => `${x(t).toFixed(1)} ${y(at).toFixed(1)}`).join('L')}" fill="none" stroke="var(--edge)" stroke-width="3.5" />
    <rect x="${x(0)}" y="228" width="560" height="22" fill="var(--pane-2)" />${strip}
    <text class="strong" x="74" y="286">Let go, and it stays ${on ? 'on' : 'off'}</text>
    <text x="300" y="286">${flipped ? `${flips.length} ${flips.length === 1 ? 'flip' : 'flips'} on the way` : 'no flip, so it counts as a tap'}</text>`;
}
