export type Point = [x: number, y: number];
export type Field = (x: number, y: number) => number;

const clamp = (value: number, from: number, to: number) => Math.min(Math.max(value, from), to);

/** The distance to a rounded rectangle around (`cx`, `cy`), as the shader's sdfRRect. */
export const slab =
  (cx: number, cy: number, width: number, height: number, radius: number): Field =>
  (x, y) => {
    const qx = Math.abs(x - cx) - width / 2 + radius;
    const qy = Math.abs(y - cy) - height / 2 + radius;
    return Math.min(Math.max(qx, qy), 0) + Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) - radius;
  };

export function outward(field: Field, x: number, y: number): Point {
  const step = 0.05;
  const gx = field(x + step, y) - field(x - step, y);
  const gy = field(x, y + step) - field(x, y - step);
  const length = Math.hypot(gx, gy) || 1;
  return [gx / length, gy / length];
}

/** The smooth union of the renderer (smoothUnionSample), or a plain smooth minimum. */
export const fuse =
  (shapes: Field[], k: number, byAngle = true): Field =>
  (x, y) => {
    let distance = shapes[0]!(x, y);
    let normal = outward(shapes[0]!, x, y);
    for (const shape of shapes.slice(1)) {
      const other = shape(x, y);
      const facing = outward(shape, x, y);
      const lengths = Math.hypot(...normal) * Math.hypot(...facing) || 1;
      const cosine = (normal[0] * facing[0] + normal[1] * facing[1]) / lengths;
      const blend = Math.max(byAngle ? k * clamp((1 - cosine) / 2, 0, 1) : k, 1e-4);
      const near = Math.max(blend - Math.abs(distance - other), 0);
      const weight = clamp(0.5 + (other - distance) / (2 * blend), 0, 1);
      distance = Math.min(distance, other) - (near * near) / (4 * blend);
      normal = [normal[0] * weight + facing[0] * (1 - weight), normal[1] * weight + facing[1] * (1 - weight)];
    }
    return distance;
  };

/** The line where `field` is `level`, as the data of an SVG path. */
export function contour(field: Field, width: number, height: number, step: number, level = 0): string {
  const next = new Map<string, { edge: string; cut: Point }>();
  for (let y = 0; y < height; y += step) {
    for (let x = 0; x < width; x += step) {
      const corners: Point[] = [[x, y], [x + step, y], [x + step, y + step], [x, y + step]];
      const values = corners.map(([cx, cy]) => field(cx, cy) - level);
      const cuts: { leaves: boolean; cut: Point; edge: string }[] = [];
      for (let i = 0; i < 4; i++) {
        const [from, to] = [corners[i]!, corners[(i + 1) % 4]!];
        const [a, b] = [values[i]!, values[(i + 1) % 4]!];
        if (a < 0 === b < 0) continue;
        const at = a / (a - b);
        cuts.push({
          leaves: a < 0,
          cut: [from[0] + at * (to[0] - from[0]), from[1] + at * (to[1] - from[1])],
          edge: `${from[0] + to[0]} ${from[1] + to[1]}`,
        });
      }
      for (let i = 0; i + 1 < cuts.length; i += 2) {
        const [out, back] = cuts[i]!.leaves ? [cuts[i]!, cuts[i + 1]!] : [cuts[i + 1]!, cuts[i]!];
        next.set(out.edge, back);
      }
    }
  }
  let path = '';
  while (next.size > 0) {
    const start = next.keys().next().value!;
    const points: string[] = [];
    let from = start;
    for (let step = next.get(from); step; step = next.get(from)) {
      next.delete(from);
      points.push(step.cut.map((value) => +value.toFixed(1)).join(' '));
      from = step.edge;
    }
    path += `M${points.join('L')}${from === start ? 'Z' : ''}`;
  }
  return path;
}

/** The data of a path through `y(x)` from `from` to `to`, placed by `sx` and `sy`. */
export function curve(
  y: (x: number) => number,
  from: number,
  to: number,
  sx: (x: number) => number,
  sy: (y: number) => number,
  steps = 120,
): string {
  const points = Array.from({ length: steps + 1 }, (_, i) => {
    const x = from + ((to - from) * i) / steps;
    return `${sx(x).toFixed(1)} ${sy(y(x)).toFixed(1)}`;
  });
  return `M${points.join('L')}`;
}

/** The point of an SVG, in its own units, under a pointer. */
export function pointIn(svg: SVGSVGElement, event: PointerEvent): Point {
  const at = new DOMPoint(event.clientX, event.clientY).matrixTransform(svg.getScreenCTM()!.inverse());
  return [at.x, at.y];
}

/** Lets a pointer or the arrow keys move `handle`, a part of `svg`. */
export function movable(svg: SVGSVGElement, handle: SVGGraphicsElement, move: (to: (from: Point) => Point) => void) {
  handle.addEventListener('pointerdown', (event) => {
    event.preventDefault();
    handle.focus({ preventScroll: true });
    handle.setPointerCapture(event.pointerId);
    let last = pointIn(svg, event);
    const follow = (moved: PointerEvent) => {
      const at = pointIn(svg, moved);
      const by: Point = [at[0] - last[0], at[1] - last[1]];
      last = at;
      move(([x, y]) => [x + by[0], y + by[1]]);
    };
    handle.addEventListener('pointermove', follow);
    const end = () => handle.removeEventListener('pointermove', follow);
    handle.addEventListener('pointerup', end, { once: true });
    handle.addEventListener('pointercancel', end, { once: true });
  });
  handle.addEventListener('keydown', (event) => {
    const by = { ArrowLeft: [-6, 0], ArrowRight: [6, 0], ArrowUp: [0, -6], ArrowDown: [0, 6] }[event.key];
    if (!by) return;
    event.preventDefault();
    move(([x, y]) => [x + by[0]!, y + by[1]!]);
  });
}
