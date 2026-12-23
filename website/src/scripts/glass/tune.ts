import type { GlassPane, GlassShape, LiquidGlassStage } from '../../../glass-webgl/dist/liquid-glass.js';
import { htmlOf, layOut, textOf } from '../../lib/glass/code.ts';
import { variedCode } from '../../lib/glass/dart.ts';
import { colorOf } from '../../lib/glass/parameters.ts';
import { lookWith, shown, tuneWidth } from '../../lib/glass/tune.ts';
import type { Tuning } from '../../lib/glass/tune.ts';
import { draw, isPhoto, photo } from './backdrops';
import type { Backdrop } from './backdrops';

type Module = typeof import('../../../glass-webgl/dist/liquid-glass.js');
let module: Promise<Module> | undefined;
const loadModule = () => (module ??= import('../../../glass-webgl/dist/liquid-glass.js'));

const isDark = () => document.documentElement.dataset.theme !== 'light';
const step = 8;

/** One figure of glass under a few controls, holding a WebGL context only while it is near the window. */
export class GlassTune extends HTMLElement {
  #tuning!: Tuning;
  #backdrop!: Backdrop;
  #stage: LiquidGlassStage | null = null;
  #pane: GlassPane | null = null;
  #near = false;
  #page = document.createElement('canvas');
  #grips: HTMLButtonElement[] = [];
  #watch: AbortController | null = null;
  #width = 0;
  #height = 0;

  connectedCallback() {
    this.#tuning ??= JSON.parse(this.dataset.tuning!) as Tuning;
    this.#backdrop = this.dataset.backdrop as Backdrop;
    this.#watch = new AbortController();
    const { signal } = this.#watch;
    this.#listen(signal);
    const seen = new IntersectionObserver((entries) => this.#come(entries.at(-1)!.isIntersecting), { rootMargin: '400px' });
    seen.observe(this);
    const sized = new ResizeObserver(() => this.#resize());
    sized.observe(this.#frame);
    const themed = new MutationObserver(() => this.#repaint());
    themed.observe(document.documentElement, { attributeFilter: ['data-theme'] });
    signal.addEventListener('abort', () => [seen, sized, themed].forEach((observer) => observer.disconnect()));
  }

  disconnectedCallback() {
    this.#watch?.abort();
    this.#release();
  }

  get #frame() {
    return this.querySelector<HTMLElement>('.stage')!;
  }

  get #theme() {
    const { theme } = this.#tuning.look;
    return { ...theme, brightness: theme.brightness ?? (isDark() ? ('dark' as const) : ('light' as const)) };
  }

  get #shapes(): GlassShape[] {
    return this.#tuning.look.shapes.map((shape) => {
      const width = Math.min(shape.width, this.#width - 16);
      return { ...shape, width, ...this.#cornerOf(shape, width) };
    });
  }

  #cornerOf({ x, y, height }: GlassShape, width: number) {
    const reach = (size: number, room: number) => Math.max(0, (room - size) / 2 - 4);
    const within = (value: number, limit: number) => Math.min(limit, Math.max(-limit, value));
    return {
      x: this.#width / 2 + within(x, reach(width, this.#width)) - width / 2,
      y: this.#height / 2 + within(y, reach(height, this.#height)) - height / 2,
    };
  }

  async #come(near: boolean) {
    this.#near = near;
    if (!near) return this.#release();
    if (this.#stage) return;
    const { LiquidGlassStage, isSupported } = await loadModule();
    if (!this.#near || this.#stage) return;
    if (!isSupported()) return this.toggleAttribute('data-unsupported', true);
    const canvas = document.createElement('canvas');
    canvas.setAttribute('aria-hidden', 'true');
    const box = this.#frame.getBoundingClientRect();
    [this.#width, this.#height] = [box.width, box.height];
    this.#stage = new LiquidGlassStage(canvas, { width: box.width, height: box.height, theme: this.#theme });
    const { settings, blend } = this.#tuning.look;
    this.#pane = this.#stage.add({ settings, blend, shapes: this.#shapes });
    const stage = this.#stage;
    await this.#paint();
    if (this.#stage !== stage) return;
    stage.render();
    this.#frame.prepend(canvas);
    this.#place();
    this.toggleAttribute('data-ready', true);
  }

  #release() {
    if (!this.#stage) return;
    this.toggleAttribute('data-ready', false);
    this.#stage.canvas.remove();
    this.#stage.dispose();
    this.#stage = null;
    this.#pane = null;
  }

  async #paint() {
    const stage = this.#stage;
    if (!stage) return;
    if (isPhoto(this.#backdrop)) {
      const image = await photo(this.#backdrop);
      if (this.#stage === stage) stage.setBackground(image, { fit: 'cover' });
      return;
    }
    await draw(this.#backdrop, this.#page, stage.width, stage.height, stage.devicePixelRatio);
    if (this.#stage === stage) stage.setBackground(this.#page, { fit: 'fill' });
  }

  async #repaint() {
    await this.#paint();
    this.#stage?.setTheme(this.#theme);
    this.#stage?.requestRender();
  }

  #resize() {
    const box = this.#frame.getBoundingClientRect();
    if (!this.#stage || (box.width === this.#width && box.height === this.#height)) return;
    [this.#width, this.#height] = [box.width, box.height];
    this.#stage.resize(box.width, box.height);
    this.#move();
    if (!isPhoto(this.#backdrop)) this.#paint();
  }

  #move() {
    const { settings, blend } = this.#tuning.look;
    this.#pane?.update({ settings, blend, shapes: this.#shapes });
    this.#stage?.setTheme(this.#theme);
    this.#stage?.requestRender();
    this.#place();
  }

  #place() {
    this.#shapes.forEach((shape, index) => {
      const grip = this.#grips[index]!;
      Object.assign(grip.style, {
        transform: `translate(${shape.x}px, ${shape.y}px)`,
        width: `${shape.width}px`,
        height: `${shape.height}px`,
        borderRadius: shape.shape === 'oval' ? '50%' : `${shape.shape === 'capsule' ? 999 : (shape.radius ?? 24)}px`,
      });
    });
  }

  #drag(index: number, dx: number, dy: number) {
    const shown = this.#shapes[index]!;
    const x = shown.x + shown.width / 2 - this.#width / 2 + dx;
    const y = shown.y + shown.height / 2 - this.#height / 2 + dy;
    const { look } = this.#tuning;
    this.#tuning.look = { ...look, shapes: look.shapes.map((shape, at) => (at === index ? { ...shape, x, y } : shape)) };
    this.#move();
  }

  #listen(signal: AbortSignal) {
    this.#grips = [...this.querySelectorAll<HTMLButtonElement>('.grip')];
    this.#grips.forEach((grip, index) => {
      let from: { x: number; y: number } | null = null;
      grip.addEventListener('pointerdown', (event) => {
        if (event.button !== 0) return;
        grip.setPointerCapture(event.pointerId);
        from = { x: event.clientX, y: event.clientY };
      }, { signal });
      grip.addEventListener('pointermove', (event) => {
        if (!from) return;
        this.#drag(index, event.clientX - from.x, event.clientY - from.y);
        from = { x: event.clientX, y: event.clientY };
      }, { signal });
      for (const end of ['pointerup', 'pointercancel'] as const) grip.addEventListener(end, () => (from = null), { signal });
      grip.addEventListener('keydown', (event) => {
        const by = event.shiftKey ? step * 4 : step;
        const moves: Record<string, [number, number]> = { ArrowLeft: [-by, 0], ArrowRight: [by, 0], ArrowUp: [0, -by], ArrowDown: [0, by] };
        const move = moves[event.key];
        if (!move) return;
        event.preventDefault();
        this.#drag(index, ...move);
      }, { signal });
    });
    this.addEventListener('input', (event) => this.#input(event.target as HTMLInputElement), { signal });
    this.querySelector('.copy')?.addEventListener('click', (event) => this.#copy(event.currentTarget as HTMLButtonElement), { signal });
  }

  #input(input: HTMLInputElement) {
    const field = input.closest<HTMLElement>('[data-control]');
    if (!field) return;
    const control = this.#tuning.controls[Number(field.dataset.control)]!;
    let value: unknown;
    if ('options' in control) value = control.options[Number(input.value)]!.value;
    else if ('toggle' in control) value = input.checked;
    else if ('color' in control) {
      const [color, strength] = field.querySelectorAll('input');
      const [r, g, b] = colorOf(color!.value);
      value = [r, g, b, Number(strength!.value)];
    } else {
      value = Number(input.value);
      field.querySelector('output')!.textContent = shown(control, value);
    }
    if (input.type === 'range') fill(input);
    this.#tuning.look = lookWith(this.#tuning, control, value);
    this.#move();
    this.querySelector('pre code')!.innerHTML = this.#code().map(htmlOf).join('\n\n');
  }

  #code() {
    return variedCode(this.#tuning.look, this.#tuning.controls).map((code) => layOut(code, { width: tuneWidth }));
  }

  async #copy(button: HTMLButtonElement) {
    await navigator.clipboard.writeText(this.#code().map(textOf).join('\n\n'));
    button.textContent = 'Copied';
    setTimeout(() => (button.textContent = 'Copy'), 1600);
  }
}

export function fill(input: HTMLInputElement) {
  const [from, to] = [Number(input.min), Number(input.max)];
  input.style.setProperty('--at', `${((Number(input.value) - from) / (to - from)) * 100}%`);
}
