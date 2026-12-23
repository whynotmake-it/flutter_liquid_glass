/** The place and speed of a spring of `duration` and `bounce` at `t`, from `from` with `speed` to `to`, as Spring solves it. */
export function springAt(t: number, { duration, bounce }: { duration: number; bounce: number }, from: number, to: number, speed = 0): [place: number, speed: number] {
  const omega = (2 * Math.PI) / duration;
  const ratio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce);
  const off = from - to;
  if (Math.abs(ratio - 1) < 1e-3) {
    const slope = speed + omega * off;
    const fade = Math.exp(-omega * t);
    return [to + (off + slope * t) * fade, (slope - omega * (off + slope * t)) * fade];
  }
  const swing = omega * Math.sqrt(1 - ratio * ratio);
  const fall = ratio * omega;
  const side = (speed + fall * off) / swing;
  const fade = Math.exp(-fall * t);
  const [cos, sin] = [Math.cos(swing * t), Math.sin(swing * t)];
  return [to + (off * cos + side * sin) * fade, ((side * swing - fall * off) * cos - (off * swing + fall * side) * sin) * fade];
}
