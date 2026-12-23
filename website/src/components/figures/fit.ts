import { finger, thumb } from './recording.ts';
import { springAt } from './spring.ts';

export const start = { mx: 378, my: 254 };

const travel = 22;
const [left, top, wide, high] = [44, 254, 596, 100];
const [columns, rows] = [40, 10];
const [shortest, longest, latest] = [0.1, 0.6, 0.04];
const x = (t: number) => left + ((t + 0.05) * wide) / 2.25;
const y = (at: number) => 148 - at * 3;

/** The rubber band past an end, as RubberBand.apply. */
const band = (at: number) => {
  const past = at < 0 ? -at : Math.max(at - travel, 0);
  const shown = (past * 12 * 0.54) / (12 + 0.54 * past);
  return at < 0 ? -shown : Math.min(at, travel) + shown;
};

/** The thumb of SwitchMotion at `times`, on a spring of `duration` that hears the recorded finger `delay` seconds late. */
function follow(duration: number, delay: number, times: number[]): number[] {
  const spring = { duration, bounce: 0.01 };
  const release = finger.at(-1)![0];
  const targets = finger.filter(([, at]) => at !== 0).map(([ms, at]) => [ms / 1000 + delay, ms === release ? 0 : band(at)] as const);
  let piece = { at: -1, from: 0, speed: 0, to: 0 };
  let next = 0;
  return times.map((t) => {
    for (; next < targets.length && targets[next]![0] <= t; next++) {
      const [at, to] = targets[next]!;
      const [from, speed] = springAt(at - piece.at, spring, piece.from, piece.to, piece.speed);
      piece = { at, from, speed, to };
    }
    return springAt(t - piece.at, spring, piece.from, piece.to, piece.speed)[0];
  });
}

const recorded = thumb.map(([ms]) => ms / 1000);
const error = (duration: number, delay: number) => {
  const places = follow(duration, delay, recorded);
  return Math.sqrt(thumb.reduce((sum, [, place], i) => sum + (places[i]! - place) ** 2, 0) / thumb.length);
};

let map: string | undefined;

function errors(): string {
  const [w, h] = [wide / columns, high / rows];
  const shades = new Map<number, string>();
  for (let row = 0; row < rows; row++) {
    for (let column = 0; column < columns; column++) {
      const off = error(shortest + ((column + 0.5) * (longest - shortest)) / columns, ((row + 0.5) * latest) / rows);
      const shade = Math.round(Math.max(1.17 - 0.5 * off, 0) * 20);
      shades.set(shade, `${shades.get(shade) ?? ''}M${(left + column * w).toFixed(1)} ${top + row * h}h${w}v${h}h-${w}z`);
    }
  }
  shades.delete(0);
  return `<g fill="var(--blue)" shape-rendering="crispEdges">${[...shades].map(([shade, cells]) => `<path opacity="${shade / 20}" d="${cells}" />`).join('')}</g>`;
}

export function draw({ mx, my }: typeof start): string {
  map ??= errors();
  const duration = shortest + ((mx - left) * (longest - shortest)) / wide;
  const delay = ((my - top) * latest) / high;
  const times = Array.from({ length: 200 }, (_, i) => -0.05 + (i * 2.25) / 199);
  const places = follow(duration, delay, times);
  return `
    <path d="M${finger.map(([ms, place]) => `${x(ms / 1000).toFixed(1)} ${y(place).toFixed(1)}`).join('L')}" fill="none" stroke="var(--ink)" stroke-width="2" stroke-dasharray="2 5" stroke-linecap="round" />
    ${thumb.map(([ms, place]) => `<circle cx="${x(ms / 1000).toFixed(1)}" cy="${y(place).toFixed(1)}" r="3" fill="none" stroke="var(--amber)" stroke-width="1.6" />`).join('')}
    <path d="M${places.map((place, i) => `${x(times[i]!).toFixed(1)} ${y(place).toFixed(1)}`).join('L')}" fill="none" stroke="var(--edge)" stroke-width="2.5" />
    <text class="strong" x="${left}" y="216">spring ${duration.toFixed(2)} s, delay ${Math.round(delay * 1000)} ms</text>
    <text class="strong" x="640" y="216" text-anchor="end">off by ${error(duration, delay).toFixed(2)} pt</text>
    <rect x="${left}" y="${top}" width="${wide}" height="${high}" fill="var(--pane)" />${map}`;
}
