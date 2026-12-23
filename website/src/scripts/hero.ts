import type { GlassPane, GlassShape, LiquidGlassStage } from '../../glass-webgl/dist/liquid-glass.js';

type Body = { x: number; y: number; vx: number; vy: number; toX: number; toY: number; w: number; h: number };

const still = matchMedia('(prefers-reduced-motion: reduce)');
const isDark = () => document.documentElement.dataset.theme !== 'light';

/** Bends the headline under it: the renderer's glass over the page's own type. */
export class HeroGlass {
  #stage: LiquidGlassStage;
  #pane: GlassPane;
  #page = document.createElement('canvas');
  #bodies: Body[] = [];
  #held: { body: Body; dx: number; dy: number; pointer: number } | null = null;
  #last = 0;
  #running = false;

  constructor(
    private root: HTMLElement,
    private canvas: HTMLCanvasElement,
    private lines: HTMLElement[],
    private photos: HTMLImageElement[],
    Stage: typeof LiquidGlassStage,
  ) {
    const { width, height } = root.getBoundingClientRect();
    this.#stage = new Stage(canvas, { width, height, theme: this.#theme() });
    this.#place(width);
    this.#pane = this.#stage.add({ settings: { kind: 'clear' }, shapes: this.#shapes(), blend: width < 800 ? 26 : 46 });
    this.#paint();
    this.#stage.render();
    root.classList.add('glazed');
    this.#listen();
    this.#run();
  }

  #theme() {
    return { brightness: isDark() ? ('dark' as const) : ('light' as const), reduceMotion: still.matches };
  }

  #place(width: number) {
    const type = this.#typeBox();
    const photo = this.photos.find((photo) => photo.offsetWidth > 0);
    const over = width < 800 && photo !== undefined;
    const scale = over ? Math.max(0.46, width / 1000) : Math.min(1, width / (width < 800 ? 800 : 1440));
    const [lens, drop] = [
      { w: 420 * scale, h: 176 * scale },
      { w: (over ? 200 : 132) * scale, h: (over ? 200 : 132) * scale },
    ];
    const [lensAt, dropAt] = over ? [[0.68, 0.82], [0.24, (photo.offsetTop + photo.offsetHeight * 0.58 - type.top) / type.height]] : [[0.66, 0.5], [0.9, 0.82]];
    const at = (x: number, y: number, size: { w: number; h: number }, from: [number, number]): Body => ({
      ...size,
      x: still.matches ? x : from[0],
      y: still.matches ? y : from[1],
      vx: 0,
      vy: 0,
      toX: x,
      toY: y,
    });
    this.#bodies = [
      at(type.left + type.width * lensAt[0], type.top + type.height * lensAt[1], lens, [type.left + type.width * 0.1, type.top + type.height * 0.24]),
      at(type.left + type.width * dropAt[0], type.top + type.height * dropAt[1], drop, [type.left + type.width * 0.02, type.top + type.height * 0.5]),
    ];
  }

  #typeBox() {
    const root = this.root.getBoundingClientRect();
    const boxes = this.lines.map((line) => line.getBoundingClientRect());
    const left = Math.min(...boxes.map((box) => box.left)) - root.left;
    const top = Math.min(...boxes.map((box) => box.top)) - root.top;
    const right = Math.max(...boxes.map((box) => box.right)) - root.left;
    const bottom = Math.max(...boxes.map((box) => box.bottom)) - root.top;
    return { left, top, width: right - left, height: bottom - top };
  }

  #shapes(): GlassShape[] {
    return this.#bodies.map((body, index) => {
      const speed = Math.hypot(body.vx, body.vy);
      const stretch = Math.min(0.14, speed / 9000);
      const along = speed ? Math.abs(body.vx) / speed : 0;
      const width = body.w * (1 + stretch * (2 * along - 1));
      const height = body.h * (1 - stretch * (2 * along - 1));
      return {
        x: body.x - width / 2,
        y: body.y - height / 2,
        width,
        height,
        shape: index === 0 ? 'capsule' : 'oval',
      };
    });
  }

  #paint() {
    const { width, height, devicePixelRatio: ratio } = this.#stage;
    this.#page.width = Math.round(width * ratio);
    this.#page.height = Math.round(height * ratio);
    const paint = this.#page.getContext('2d')!;
    const style = getComputedStyle(this.root);
    paint.scale(ratio, ratio);
    paint.fillStyle = style.getPropertyValue('--ground');
    paint.fillRect(0, 0, width, height);
    this.#photo(paint);
    paint.fillStyle = style.getPropertyValue('--ink');
    paint.textBaseline = 'alphabetic';
    const root = this.root.getBoundingClientRect();
    for (const line of this.lines) {
      const font = getComputedStyle(line);
      paint.font = `${font.fontWeight} ${font.fontSize} ${font.fontFamily}`;
      paint.letterSpacing = font.letterSpacing;
      const box = line.getBoundingClientRect();
      const metrics = paint.measureText(line.textContent!);
      const ascent = metrics.fontBoundingBoxAscent;
      const descent = metrics.fontBoundingBoxDescent;
      const baseline = box.top - root.top + (box.height - ascent - descent) / 2 + ascent;
      paint.fillText(line.textContent!, box.left - root.left, baseline);
    }
    this.#stage.setBackground(this.#page, { fit: 'fill' });
  }

  #photo(paint: CanvasRenderingContext2D) {
    const photo = this.photos.find((photo) => photo.offsetWidth > 0);
    if (!photo?.complete || !photo.naturalWidth) return;
    const root = this.root.getBoundingClientRect();
    const box = photo.getBoundingClientRect();
    const scale = Math.max(box.width / photo.naturalWidth, box.height / photo.naturalHeight);
    const [w, h] = [box.width / scale, box.height / scale];
    paint.drawImage(
      photo,
      (photo.naturalWidth - w) / 2,
      (photo.naturalHeight - h) / 2,
      w,
      h,
      box.left - root.left,
      box.top - root.top,
      box.width,
      box.height,
    );
  }

  #listen() {
    for (const photo of this.photos) {
      photo.addEventListener('load', () => {
        this.#paint();
        this.#stage.requestRender();
      });
    }
    const at = (event: PointerEvent) => {
      const box = this.canvas.getBoundingClientRect();
      return [event.clientX - box.left, event.clientY - box.top] as const;
    };
    const bodyAt = (x: number, y: number) =>
      [...this.#bodies].reverse().find((body) => Math.abs(x - body.x) < body.w / 2 && Math.abs(y - body.y) < body.h / 2);

    this.canvas.addEventListener('pointerdown', (event) => {
      const [x, y] = at(event);
      const body = bodyAt(x, y);
      if (!body) return;
      event.preventDefault();
      this.canvas.setPointerCapture(event.pointerId);
      this.#held = { body, dx: x - body.x, dy: y - body.y, pointer: event.pointerId };
      this.canvas.classList.add('held');
    });
    this.canvas.addEventListener('pointermove', (event) => {
      const [x, y] = at(event);
      if (!this.#held) {
        this.canvas.classList.toggle('over', bodyAt(x, y) !== undefined);
        return;
      }
      this.#held.body.toX = x - this.#held.dx;
      this.#held.body.toY = y - this.#held.dy;
      this.#run();
    });
    const release = () => {
      this.#held = null;
      this.canvas.classList.remove('held');
    };
    this.canvas.addEventListener('pointerup', release);
    this.canvas.addEventListener('pointercancel', release);
    this.canvas.addEventListener('touchmove', (event) => this.#held && event.preventDefault(), { passive: false });

    new MutationObserver(() => {
      this.#stage.setTheme(this.#theme());
      this.#paint();
      this.#stage.requestRender();
    }).observe(document.documentElement, { attributeFilter: ['data-theme'] });

    let width = this.#stage.width;
    new ResizeObserver(() => {
      const box = this.root.getBoundingClientRect();
      this.#stage.resize(box.width, box.height);
      if (box.width !== width) this.#place(box.width);
      width = box.width;
      this.#paint();
      this.#run();
    }).observe(this.root);
  }

  #run() {
    if (this.#running) return;
    this.#running = true;
    this.#last = performance.now();
    requestAnimationFrame(this.#tick);
  }

  #tick = (now: number) => {
    let left = Math.min(0.05, (now - this.#last) / 1000);
    this.#last = now;
    let moving = this.#held !== null;
    while (left > 0) {
      const dt = Math.min(1 / 240, left);
      left -= dt;
      for (const body of this.#bodies) {
        const held = this.#held?.body === body;
        const stiffness = held ? 520 : 26;
        const damping = 2 * Math.sqrt(stiffness) * (held ? 0.86 : 0.9);
        body.vx += ((body.toX - body.x) * stiffness - body.vx * damping) * dt;
        body.vy += ((body.toY - body.y) * stiffness - body.vy * damping) * dt;
        body.x += body.vx * dt;
        body.y += body.vy * dt;
      }
    }
    for (const body of this.#bodies) {
      if (Math.hypot(body.vx, body.vy) > 0.4 || Math.hypot(body.toX - body.x, body.toY - body.y) > 0.2) moving = true;
    }
    this.#pane.shapes = this.#shapes();
    this.#stage.requestRender();
    this.#running = moving;
    if (moving) requestAnimationFrame(this.#tick);
  };
}
