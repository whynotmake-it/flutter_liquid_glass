import type { LiquidGlassStage } from '../../../glass-webgl/dist/liquid-glass.js';

type Attributes = Record<string, string | number>;
type Pose = { tilt: number; turn: number; scale: number; x: number; y: number };
/** A picture twice as tall as its row, shown from `up` points down. */
type Strip = { src: string; up: number };
/** The copy as the renderer's plan lays it out: its box in points, its size and the two passes' levels in pixels. */
export type Copy = { box: [x: number, y: number, width: number, height: number]; width: number; height: number; levels: number[] };

export const sheet = { width: 402, height: 268 };
export const bar = { x: 16, y: 160, width: 370, height: 56 };
export const density = 3;
export const moved = 17;
export const row = 70;
export const tops = [-22, 48, 118, 188, 258];
export const names = ['Dunes', 'Peaks', 'Coast', 'Bloom', 'Night'];
export const chip = { x: 28, y: 20, height: 26 };
export const chipWidth = 66;
export const icons = 'M42 181a6 6 0 1 0 .01 0M46.500 191.500l5 5M358 181v14M351 188h14';
export const motifs = [
  'M110 58C170 20 210 14 246 34S330 62 390 26M150 62C200 44 240 44 282 62',
  'M110 60L160 24L182 42L226 12L262 44L292 28L350 60',
  'M112 26q14 -10 28 0t28 0t28 0t28 0t28 0t28 0t28 0t28 0M126 48q14 -10 28 0t28 0t28 0t28 0t28 0t28 0t28 0',
  'M150 35a16 16 0 1 0 32 0a16 16 0 1 0 -32 0M160 35a6 6 0 1 0 12 0a6 6 0 1 0 -12 0M226 40a19 19 0 1 0 38 0a19 19 0 1 0 -38 0M238 40a7 7 0 1 0 14 0a7 7 0 1 0 -14 0M314 32a15 15 0 1 0 30 0a15 15 0 1 0 -30 0M324 32a5 5 0 1 0 10 0a5 5 0 1 0 -10 0',
  'M110 58L170 40L206 52L262 30L310 54L390 42M150 18h.01M214 22h.01M290 14h.01M352 24h.01',
];
export const depths = [0, 3, 6, 10, 15, 21];

export const steps = [
  { name: 'animate', says: 'A frame begins. The list scrolls on, so it should lie 17 points higher now. The screen still shows the last frame.' },
  { name: 'build', says: 'No widget changed, so none is built. The layers the last frame painted still stand. Here they are lifted off the screen.' },
  { name: 'layout', says: 'The rows get their new places, and one more comes into sight below. The bar keeps its size.' },
  { name: 'paint', says: 'The rows are finished layers, so they only move. The new one is painted. Nobody calls the bar.' },
  { name: 'gap', says: 'Paint is over and the scene not begun. Now the bar\'s size, its place and what lies under it are all known, and the glass is planned.' },
  { name: 'scene', says: 'The layers and the plan become one scene, a list of work for the GPU. No pixel of this frame exists yet.' },
  { name: 'copy', says: 'The GPU first draws what lies under the bar into memory, with a margin around it. One pixel stands for four of the screen.' },
  { name: 'blur', says: 'Two short passes shrink the copy to fewer and fewer pixels. Stretched again it is blurred, and glass mixes the blur it needs.' },
  { name: 'page', says: 'The page is drawn as it would be without glass, sharp under the bar too.' },
  { name: 'glass', says: 'Then the bar\'s turn. For each of its pixels the shader first works out how far the edge is.' },
] as const;
export const shades = 'From that it bends the look, reads the copy, blurs, colors and adds light.';
export const done = 'The frame is on the screen. The page moved by 17 points, and what the glass shows moved with it.';
export const lines = [...steps.map(({ name, says }) => ({ name, says })), { name: 'glass', says: shades }, { name: 'done', says: done }];
export const lineAt = (at: number) => (at >= 9.96 ? 11 : at >= 9.42 ? 10 : Math.min(9, Math.floor(at)));

/** Where the figure rests before it plays, and for who asks for less motion. */
export const rest = 4.8;
export const wideFrom = 560;

const clamp = (value: number) => Math.min(Math.max(value, 0), 1);
const ease = (at: number, from: number, to: number) => {
  const part = clamp((at - from) / (to - from));
  return part * part * (3 - 2 * part);
};
const mix = (from: number, to: number, part: number) => from + (to - from) * part;
const mixed = (from: Pose, to: Pose, part: number): Pose => ({
  tilt: mix(from.tilt, to.tilt, part),
  turn: mix(from.turn, to.turn, part),
  scale: mix(from.scale, to.scale, 1 - (1 - part) ** 4),
  x: mix(from.x, to.x, part),
  y: mix(from.y, to.y, part),
});
const n = (value: number) => +value.toFixed(3);

const heights = { list: 128, bar: 206 };

export function layout(width: number) {
  const wide = width >= wideFrom;
  const height = wide ? 430 : 336;
  const flat = (scale: number, x: number, y: number): Pose => ({ tilt: 0, turn: 0, scale, x, y });
  const finished = Math.min(1.5, (width - (wide ? 32 : 16)) / sheet.width);
  const work = wide ? Math.min(1.14, (width - 66) / (sheet.width * 1.5)) : (width - 24) / sheet.width;
  const apart = Math.min(1.1, (width - 12) / 512);
  const left = wide ? (width - sheet.width * work * 1.5 - 28) / 2 : 12;
  const top = wide ? (height - sheet.height * work) / 2 : 12;
  return {
    width,
    height,
    wide,
    finished: flat(finished, width / 2, height / 2),
    work: flat(work, left + (sheet.width * work) / 2, top + (sheet.height * work) / 2),
    apart: { tilt: 0.91, turn: -0.42, scale: apart, x: width / 2 - 8 * apart, y: height / 2 + 54 * apart },
    memory: wide
      ? { x: left + sheet.width * work + 28, y: top, width: (sheet.width * work) / 2, right: 0, down: 1 }
      : { x: left, y: top + sheet.height * work + 16, width: (sheet.width * work - 20) / 3, right: 1, down: 0 },
  };
}
export type Layout = ReturnType<typeof layout>;

function place({ tilt, turn, scale, x, y }: Pose, px: number, py: number, z = 0): [number, number] {
  const [dx, dy] = [px - sheet.width / 2, py - sheet.height / 2];
  return [
    x + scale * (dx * Math.cos(turn) - dy * Math.sin(turn)),
    y + scale * ((dx * Math.sin(turn) + dy * Math.cos(turn)) * Math.cos(tilt) - z * Math.sin(tilt)),
  ];
}

function matrix(pose: Pose, z = 0) {
  const { tilt, turn, scale } = pose;
  const [e, f] = place(pose, 0, 0, z);
  const lean = Math.cos(tilt);
  return `matrix(${[Math.cos(turn) * scale, Math.sin(turn) * lean * scale, -Math.sin(turn) * scale, Math.cos(turn) * lean * scale, e, f].map(n).join(' ')})`;
}

/** What each part of the drawing is at the moment `at`, counted in steps from 0 to 10. */
export function scene(at: number, on: Layout, copy: Copy): Record<string, Attributes> {
  const opened = ease(at, 1, 1.75);
  const raised = ease(at, 1, 1.2);
  const folded = ease(at, 5.1, 5.85);
  const shown = ease(at, 9.86, 10);
  const pose = at < 5 ? mixed(on.finished, on.apart, opened) : at < 9 ? mixed(on.apart, on.work, folded) : mixed(on.work, on.finished, shown);
  const lift = opened * (1 - folded);
  const [listAt, barAt] = [heights.list * lift, heights.bar * lift];

  const planned = ease(at, 4, 4.3) * (1 - ease(at, 5.2, 5.8));
  const known = ease(at, 2.1, 2.7);
  const painted = ease(at, 3.1, 3.7);
  const reach = ease(at, 4.4, 4.8);
  const cut = ease(at, 5.1, 5.85);

  const taken = ease(at, 6.02, 6.3);
  const away = ease(at, 6.3, 6.85);
  const small = [clamp((at - 7.03) / 0.42), clamp((at - 7.5) / 0.42)];
  const pageRows = tops.reduce((sum, _, i) => sum + ease(at, 8.05 + i * 0.16, 8.3 + i * 0.16) * row, 0) + tops[0]!;
  const measured = ease(at, 9.02, 9.4);
  const wiped = ease(at, 9.42, 9.84);
  const kept = 1 - ease(at, 9.84, 9.92);

  const [bx, by, bw, bh] = copy.box;
  const box = {
    x: mix(bar.x, bx, reach),
    y: mix(bar.y, by, reach),
    width: mix(bar.width, bw, reach),
    height: mix(bar.height, bh, reach),
  };
  const from = boxOn(on.work, copy);
  const slot = { width: on.memory.width, height: (on.memory.width * copy.height) / copy.width };
  const slots = [0, 1, 2].map((i) => ({
    x: on.memory.x + i * on.memory.right * (slot.width + 10),
    y: on.memory.y + i * on.memory.down * (slot.height + 36),
    ...slot,
  }));
  const tile = between(from, slots[0]!, away);
  const levels = copy.levels.map((level, i) => {
    const [before, after] = [slots[i]!, slots[i + 1]!];
    const shrunk = shrink(after, 1 / 2 ** level);
    const seen = small[i]! < 0.6 ? between(before, shrunk, small[i]! / 0.6) : between(shrunk, after, (small[i]! - 0.6) / 0.4);
    return { ...rounded(seen), opacity: small[i]! > 0 ? n(kept) : 0 };
  });
  const inOne = copy.levels.map((level) => `${2 ** level} x ${2 ** level} ${on.wide ? 'pixels ' : ''}in one`);
  const sizes = [`${copy.width} x ${copy.height} ${on.wide ? 'pixels' : 'px'}`, ...inOne].map((text, i) => ({
    x: n(slots[i]!.x),
    y: n(slots[i]!.y + slot.height + 17),
    opacity: n([ease(at, 6.75, 6.95), ...small.map((part) => ease(part, 0.8, 1))][i]! * kept),
    text,
  }));
  const wipe = wiped * sheet.width;
  const read = clamp((wipe * density - bx * density) / (bw * density));

  const nearBar = place(pose, bar.x + bar.width, bar.y + bar.height / 2, barAt);
  const nearList = place(pose, 0, mix(mix(tops[0]! + moved, tops[0]!, painted) + 8, by + 6, ease(at, 4.1, 4.4)), listAt);
  const nearScreen = place(pose, sheet.width, sheet.height - 16, 0);
  const named = ease(at, 1.6, 1.85) * (1 - ease(at, 5, 5.15));
  const [side, end] = on.wide ? [24, 26] : [12, 14];
  const [right, low] = [on.width - side, on.height - end];
  const amber = at >= 4 ? 'var(--amber)' : 'var(--ink-2)';

  const drops = [
    [bar.x + 28, bar.y],
    [bar.x + bar.width - 28, bar.y],
    [bar.x + 28, bar.y + bar.height],
    [bar.x + bar.width - 28, bar.y + bar.height],
  ].map(([x, y]) => `M${place(pose, x!, y!, barAt).map(n).join(' ')}L${place(pose, x!, y!, mix(barAt, listAt, ease(at, 4.1, 4.45))).map(n).join(' ')}`);

  const sign = place(pose, sheet.width - 96, tops[1]! + moved);
  const due = ease(at, 0.2, 0.8);
  return {
    screen: { transform: matrix(pose) },
    list: { transform: matrix(pose, listAt), opacity: at < 9.86 ? n(raised) : 0 },
    listcut: {
      x: 0,
      width: sheet.width,
      y: n(mix(-24, 0, cut)),
      height: n(mix(354 + 24, sheet.height, cut)),
      rx: n(mix(0, 12, cut)),
    },
    rows: { transform: `translate(0 ${n(moved * (1 - painted))})` },
    fresh: { opacity: n(painted) },
    places: { opacity: n(known * (1 - ease(at, 3.6, 3.9))), transform: `translate(0 ${n(moved * (1 - known))})` },
    box: { ...box, opacity: n(ease(at, 4.35, 4.5) * (1 - away)), stroke: at < 6 ? 'var(--amber)' : 'var(--blue)', fill: at < 6 ? 'var(--amber-wash)' : 'none' },
    drops: { d: drops.join(''), opacity: n(planned) },
    barfill: { 'fill-opacity': n(0.7 * (1 - ease(at, 8, 8.5))) },
    bar: { transform: matrix(pose, barAt), opacity: at < 9.84 ? n(raised) : 0, stroke: planned > 0.4 ? 'var(--amber)' : 'var(--ink-2)' },
    page: { transform: matrix(pose), opacity: at > 8 ? 1 : 0 },
    pagecut: { x: 0, y: 0, width: sheet.width, height: n(clamp(pageRows / sheet.height) * sheet.height) },
    distance: { transform: matrix(pose), opacity: wiped < 1 ? n(ease(at, 9, 9.12)) : 0 },
    ...Object.fromEntries(depths.map((_, i) => [`depth${i}`, { opacity: n(ease(measured, i / 7, (i + 2) / 7)) }])),
    glass: { transform: matrix(pose), opacity: wiped > 0 ? 1 : 0 },
    glasscut: { x: 0, y: 0, width: n(wipe), height: sheet.height },
    front: { transform: matrix(pose), opacity: wiped > 0 && wiped < 1 ? 1 : 0 },
    frontline: { d: `M${n(wipe)} ${bar.y - 8}v${bar.height + 16}` },
    copy: { ...rounded(tile), opacity: n(taken * kept) },
    copyframe: { ...rounded(tile), opacity: n(taken * kept) },
    reading: { d: slots.map(({ x, y, width, height }) => `M${n(x + read * width)} ${n(y - 4)}v${n(height + 8)}`).join(''), opacity: wiped > 0 && wiped < 1 ? 1 : 0 },
    level0: levels[0]!,
    level1: levels[1]!,
    levelframe0: levels[0]!,
    levelframe1: levels[1]!,
    size0: sizes[0]!,
    size1: sizes[1]!,
    size2: sizes[2]!,
    due: {
      transform: matrix(pose),
      opacity: n(ease(at, 0.05, 0.2) * (1 - ease(at, 1, 1.2))),
    },
    dueband: { y: n(tops[1]! + moved * (1 - due)), height: n(moved * due) },
    duesign: { transform: `translate(${n(sign[0])} ${n(sign[1])})`, opacity: n(ease(at, 0.05, 0.2) * (1 - ease(at, 1, 1.2))) },
    duetext: { text: `${Math.round(moved * due)} points up` },
    leads: {
      d: `M${right - 3} ${end + 20}V${n(nearBar[1])}H${n(nearBar[0] + 5)}M${side + 3} ${end + 20}V${n(nearList[1])}H${n(nearList[0] - 4)}M${right - 3} ${low - 17}V${n(nearScreen[1])}H${n(nearScreen[0] + 5)}`,
      opacity: n(named),
    },
    barlabel: { x: right, y: end + 12, opacity: n(named), color: amber, text: at < 2 ? 'the bar\'s layer' : at < 3 ? 'the bar: 370 x 56' : at < 4 ? 'the bar: not touched' : 'its size and its place' },
    listlabel: {
      x: side,
      y: end + 12,
      opacity: n(named),
      color: amber,
      text: at < 2 ? 'the list\'s layers' : at < 3 ? 'their new places' : at < 4 ? (on.wide ? 'moved, and one painted' : 'only moved') : at < 4.4 || !on.wide ? 'what lies under it' : 'what lies under it, and a margin',
    },
    screenlabel: { x: right, y: low, opacity: n(named), text: 'still on the screen: the last frame' },
  };
}

type Rect = { x: number; y: number; width: number; height: number };

const rounded = ({ x, y, width, height }: Rect) => ({ x: n(x), y: n(y), width: n(width), height: n(height) });

const between = (from: Rect, to: Rect, part: number): Rect => ({
  x: mix(from.x, to.x, part),
  y: mix(from.y, to.y, part),
  width: mix(from.width, to.width, part),
  height: mix(from.height, to.height, part),
});

const shrink = ({ x, y, width, height }: Rect, by: number): Rect => ({
  x: x + (width * (1 - by)) / 2,
  y: y + (height * (1 - by)) / 2,
  width: width * by,
  height: height * by,
});

function boxOn(pose: Pose, { box: [x, y, width, height] }: Copy): Rect {
  const [left, top] = place(pose, x, y);
  return { x: left, y: top, width: width * pose.scale, height: height * pose.scale };
}

type Pictures = Record<'last' | 'page' | 'glass' | 'copy' | 'level0' | 'level1', string>;

const decoded = async (src: string) => {
  const image = new Image();
  image.src = src;
  await image.decode();
  return image;
};

const canvas = (width: number, height: number) => {
  const made = document.createElement('canvas');
  [made.width, made.height] = [width, height];
  const paint = made.getContext('2d')!;
  paint.imageSmoothingQuality = 'high';
  return [made, paint] as const;
};

const addressOf = async (from: HTMLCanvasElement) => {
  const blob = await new Promise<Blob | null>((resolve) => from.toBlob(resolve));
  const url = URL.createObjectURL(blob!);
  await decoded(url);
  return url;
};

/** Draws the frame's pictures once, the glass in them with the renderer's shader, and lets the GPU go. */
export async function pictures(strips: Strip[], copy: Copy, dark: boolean): Promise<Pictures & { real: boolean }> {
  const [{ LiquidGlassStage, isSupported }, photos] = await Promise.all([
    import('../../../glass-webgl/dist/liquid-glass.js'),
    Promise.all(strips.map(({ src }) => decoded(src))),
    document.fonts.load('640 17px Archivo'),
  ]);
  const color = (name: string) => getComputedStyle(document.documentElement).getPropertyValue(name);
  const write = (paint: CanvasRenderingContext2D, text: string, x: number, y: number, size: number) => {
    paint.font = `640 ${size}px Archivo, system-ui, sans-serif`;
    paint.textAlign = 'center';
    paint.fillText(text, x, y);
  };
  const pageAt = (shift: number) => {
    const [made, paint] = canvas(sheet.width * density, sheet.height * density);
    paint.scale(density, density);
    tops.forEach((top, i) => {
      const { naturalWidth, naturalHeight } = photos[i]!;
      paint.drawImage(photos[i]!, 0, (strips[i]!.up / row / 2) * naturalHeight, naturalWidth, naturalHeight / 2, 0, top + shift, sheet.width, row);
      paint.fillStyle = color('--ground');
      paint.beginPath();
      paint.roundRect(chip.x, top + shift + chip.y, chipWidth, chip.height, 8);
      paint.fill();
      paint.fillStyle = color('--ink');
      write(paint, names[i]!, chip.x + chipWidth / 2, top + shift + chip.y + 18, 14);
    });
    return made;
  };
  const [last, page] = [pageAt(moved), pageAt(0)];
  const [small, onSmall] = canvas(copy.width, copy.height);
  const [bx, by, bw, bh] = copy.box.map((value) => value * density) as Copy['box'];
  onSmall.drawImage(page, bx, by, bw, bh, 0, 0, copy.width, copy.height);
  let from = small;
  const levels = copy.levels.map((level) => {
    const [made, paint] = canvas(Math.ceil(copy.width / 2 ** level), Math.ceil(copy.height / 2 ** level));
    paint.drawImage(from, 0, 0, made.width, made.height);
    from = made;
    return made;
  });
  const real = isSupported();
  const glazed = real ? await glaze(LiquidGlassStage, [last, page], dark) : [last, pageAt(0)];
  for (const picture of glazed) {
    const paint = picture.getContext('2d')!;
    paint.setTransform(density, 0, 0, density, 0, 0);
    if (!real) {
      paint.fillStyle = color('--pane');
      paint.beginPath();
      paint.roundRect(bar.x, bar.y, bar.width, bar.height, bar.height / 2);
      paint.fill();
    }
    paint.fillStyle = paint.strokeStyle = color('--ink');
    write(paint, 'Places', sheet.width / 2, bar.y + 34, 17);
    paint.lineWidth = 2;
    paint.lineCap = 'round';
    paint.stroke(new Path2D(icons));
  }
  const [lastUrl, glassUrl, pageUrl, copyUrl, level0, level1] = await Promise.all([glazed[0]!, glazed[1]!, page, small, ...levels].map(addressOf));
  return { last: lastUrl!, glass: glassUrl!, page: pageUrl!, copy: copyUrl!, level0: level0!, level1: level1!, real };
}

async function glaze(Stage: typeof LiquidGlassStage, pages: HTMLCanvasElement[], dark: boolean) {
  const stage = new Stage(document.createElement('canvas'), {
    ...sheet,
    devicePixelRatio: density,
    theme: { brightness: dark ? 'dark' : 'light' },
    fit: 'fill',
  });
  stage.add({ settings: { kind: 'regular' }, shapes: [{ ...bar, shape: 'superellipse', radius: bar.height / 2 }] });
  await stage.whenReady();
  const drawn = pages.map((page) => {
    stage.setBackground(page);
    stage.render();
    const [made, paint] = canvas(page.width, page.height);
    paint.drawImage(stage.canvas, 0, 0);
    return made;
  });
  stage.dispose();
  return drawn;
}

const pace = [2300, 2000, 2300, 2600, 3900, 1900, 2500, 2200, 2100, 4200];

/** The figure's element: its slider, what it shows at each moment, and its one run on its own. */
export function defineFrame(tag: string) {
  if (customElements.get(tag)) return;
  customElements.define(
    tag,
    class extends HTMLElement {
      #at = rest;
      #on = layout(752);
      #copy!: Copy;
      #edges: number[] = [];
      #parts = new Map<string, Element>();
      #set = new Map<string, string | number>();
      #lines: HTMLElement[] = [];
      #marks: HTMLElement[] = [];
      #slider!: HTMLInputElement;
      #frame = 0;
      #run: { from: number; since: number; phase: 'back' | 'on' } | null = null;
      #touched = matchMedia('(prefers-reduced-motion: reduce)').matches;
      #seen = false;
      #pictures = new Map<boolean, ReturnType<typeof pictures>>();
      #left = new AbortController();

      connectedCallback() {
        this.#copy = JSON.parse(this.dataset.copy!) as Copy;
        this.querySelectorAll('[data-part]').forEach((part) => this.#parts.set((part as SVGElement).dataset.part!, part));
        this.#lines = [...this.querySelectorAll<HTMLElement>('[data-line]')];
        this.#marks = [...this.querySelectorAll<HTMLElement>('[data-step]')];
        this.#slider = this.querySelector('input')!;
        this.#slider.disabled = false;
        const { signal } = (this.#left = new AbortController());
        this.#slider.addEventListener('input', () => this.#go(this.#momentAt(+this.#slider.value / 1000)), { signal });
        for (const touch of ['pointerdown', 'keydown'] as const) this.#slider.addEventListener(touch, () => this.#stop(), { signal });
        this.#slider.addEventListener('keydown', (event) => this.#key(event), { signal });

        const stage = this.querySelector<HTMLElement>('.stage')!;
        const sized = new ResizeObserver(() => {
          this.#measure(stage);
          this.#show();
        });
        sized.observe(stage);
        const near = new IntersectionObserver(
          (entries) => {
            if (!entries.at(-1)!.isIntersecting) return;
            near.disconnect();
            this.#picture();
          },
          { rootMargin: '600px' },
        );
        near.observe(this);
        const seen = new IntersectionObserver((entries) => this.#look(entries.at(-1)!.intersectionRatio >= 0.9), { threshold: [0, 0.9] });
        seen.observe(this.#slider.parentElement!);
        const themed = new MutationObserver(() => this.#pictures.size && this.#picture());
        themed.observe(document.documentElement, { attributeFilter: ['data-theme'] });
        signal.addEventListener('abort', () => [sized, near, seen, themed].forEach((observer) => observer.disconnect()));
      }

      disconnectedCallback() {
        this.#left.abort();
        this.#stop();
        cancelAnimationFrame(this.#frame);
      }

      #measure(stage: HTMLElement) {
        this.#on = layout(stage.clientWidth);
        stage.querySelector('svg')!.setAttribute('viewBox', `0 0 ${this.#on.width} ${this.#on.height}`);
        const track = this.#slider.parentElement!.getBoundingClientRect();
        this.#edges = [...this.#marks.map((mark) => (mark.getBoundingClientRect().left - track.left) / track.width), 1];
        this.#edges[0] = 0;
      }

      #momentAt(share: number) {
        const step = Math.max(0, this.#edges.findLastIndex((edge, i) => i < steps.length && edge <= share));
        return step + (share - this.#edges[step]!) / (this.#edges[step + 1]! - this.#edges[step]!);
      }

      #shareOf(at: number) {
        const step = Math.min(steps.length - 1, Math.floor(at));
        return mix(this.#edges[step]!, this.#edges[step + 1]!, at - step);
      }

      #key(event: KeyboardEvent) {
        const by = { ArrowRight: 0.2, ArrowUp: 0.2, ArrowLeft: -0.2, ArrowDown: -0.2, PageUp: 1, PageDown: -1 }[event.key];
        if (!by) return;
        event.preventDefault();
        this.#go(Math.round((this.#at + by) * 5) / 5);
      }

      #go(at: number) {
        this.#at = Math.min(Math.max(at, 0), steps.length);
        this.#frame ||= requestAnimationFrame(() => {
          this.#frame = 0;
          this.#show();
        });
      }

      #show() {
        const share = this.#shareOf(this.#at);
        const line = lineAt(this.#at);
        this.style.setProperty('--at', `${share * 100}%`);
        if (document.activeElement !== this.#slider || !this.#slider.matches(':active')) this.#slider.value = `${share * 1000}`;
        if (this.dataset.line !== `${line}`) {
          this.dataset.line = `${line}`;
          this.#lines.forEach((each, i) => each.toggleAttribute('data-now', i === line));
          const step = Math.min(steps.length - 1, line);
          this.#marks.forEach((mark, i) => mark.toggleAttribute('data-now', i === step));
          this.#slider.setAttribute('aria-valuetext', `${lines[line]!.name}. ${this.#lines[line]!.textContent!.trim()}`);
        }
        for (const [name, attributes] of Object.entries(scene(this.#at, this.#on, this.#copy))) {
          const part = this.#parts.get(name)!;
          for (const [key, value] of Object.entries(attributes)) {
            if (this.#set.get(`${name} ${key}`) === value) continue;
            this.#set.set(`${name} ${key}`, value);
            if (key === 'text') part.textContent = `${value}`;
            else part.setAttribute(key, `${value}`);
          }
        }
      }

      async #picture() {
        const dark = document.documentElement.dataset.theme !== 'light';
        if (!this.#pictures.has(dark)) this.#pictures.set(dark, pictures(JSON.parse(this.dataset.strips!), this.#copy, dark));
        const { real, ...drawn } = await this.#pictures.get(dark)!;
        if (dark !== (document.documentElement.dataset.theme !== 'light')) return;
        for (const [name, url] of Object.entries(drawn)) this.querySelector(`[data-picture="${name}"]`)!.setAttribute('href', url);
        this.toggleAttribute('data-plain', !real);
        this.dataset.ready = '';
        this.#look(this.#seen);
      }

      #look(seen: boolean) {
        this.#seen = seen;
        if (this.#touched || this.dataset.ready === undefined || !seen) return;
        this.#run ??= { from: this.#at, since: 0, phase: 'back' };
        this.#run.since = 0;
        this.#frame ||= requestAnimationFrame(this.#tick);
      }

      #stop() {
        this.#touched = true;
        this.#run = null;
      }

      #tick = (now: number) => {
        this.#frame = 0;
        const run = this.#run;
        if (!run || !this.#seen) return;
        const spent = run.since ? Math.min(now - run.since, 50) : 0;
        run.since = now;
        if (run.phase === 'back') {
          this.#at = Math.max(0, this.#at - (spent / 1100) * run.from);
          if (this.#at === 0) run.phase = 'on';
        } else {
          this.#at = Math.min(steps.length, this.#at + spent / pace[Math.min(steps.length - 1, Math.floor(this.#at))]!);
        }
        this.#show();
        if (this.#at === steps.length) return this.#stop();
        this.#frame = requestAnimationFrame(this.#tick);
      };
    },
  );
}
