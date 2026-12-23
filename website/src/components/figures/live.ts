import { movable } from './field.ts';

export type State = Record<string, number | string>;

/**
 * Defines the element [tag] of a figure that `draw` draws from its state: into
 * its [data-scene], again whenever an input named after a value changes or a
 * [data-handle="x y"] is dragged within its [data-within="left top right bottom"].
 */
export function enliven<S extends State>(tag: string, start: S, draw: (state: S) => string, watch?: (figure: HTMLElement, state: S) => void) {
  if (customElements.get(tag)) return;
  customElements.define(
    tag,
    class extends HTMLElement {
      connectedCallback() {
        const state: S = { ...start };
        const set = (name: string, value: number | string) => ((state as State)[name] = value);
        const scene = this.querySelector('[data-scene]')!;
        const handles = [...this.querySelectorAll<SVGGraphicsElement>('[data-handle]')];
        const inputs = [...this.querySelectorAll<HTMLInputElement>('input')];
        const show = () => {
          scene.innerHTML = draw(state);
          for (const handle of handles) {
            const [x, y] = handle.dataset.handle!.split(' ');
            handle.setAttribute('transform', `translate(${state[x!]} ${state[y!]})`);
          }
          for (const input of inputs) {
            if (input.type !== 'range') continue;
            input.style.setProperty('--at', `${((+input.value - +input.min) / (+input.max - +input.min)) * 100}%`);
            const output = input.parentElement!.querySelector('output');
            if (output) output.textContent = `${input.value}${output.dataset.unit ?? ''}`;
          }
          watch?.(this, state);
        };
        for (const input of inputs) {
          input.addEventListener('input', () => {
            set(input.name.split(':')[0]!, input.type === 'range' ? +input.value : input.value);
            show();
          });
        }
        for (const handle of handles) {
          const [x, y] = handle.dataset.handle!.split(' ') as [string, string];
          const [left, top, right, bottom] = handle.dataset.within!.split(' ').map(Number) as [number, number, number, number];
          const free = { x: +state[x]!, y: +state[y]! };
          movable(handle.ownerSVGElement!, handle, (to) => {
            [free.x, free.y] = to([free.x, free.y]);
            set(x, Math.min(Math.max(free.x, left), right));
            set(y, Math.min(Math.max(free.y, top), bottom));
            show();
          });
          handle.addEventListener('lostpointercapture', () => Object.assign(free, { x: state[x], y: state[y] }));
        }
        this.dataset.ready = '';
        show();
      }
    },
  );
}
