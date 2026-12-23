import type { GlassPane, GlassSettings, LiquidGlassStage } from '../../../glass-webgl/dist/liquid-glass.js';
import { htmlOf, textOf } from '../../lib/glass/code.ts';
import { costOf, countedRatio, totalOf } from '../../lib/glass/cost.ts';
import { boundsOf, decodeLab, encodeLab, inkOn, labCode, mostLayers, mostShapes } from '../../lib/glass/lab.ts';
import type { Lab, LabLayer, LabShape } from '../../lib/glass/lab.ts';
import { colorModels, colorOf, kinds, parameters, shapeNames } from '../../lib/glass/parameters.ts';
import { presets } from '../../lib/glass/presets.ts';
import { draw, isPhoto, photo } from './backdrops';
import type { Drawn } from './backdrops';
import { choiceField, colorField, colorOfField, fillRange, parameterField, rangeField, selectField, shownIn, textField, toggleField } from './fields';

type Module = typeof import('../../../glass-webgl/dist/liquid-glass.js');
type Bag = Record<string, unknown>;

const prefix = '#look=';
const margin = 28;
const isDark = () => document.documentElement.dataset.theme !== 'light';
const copyOf = <T>(value: T): T => structuredClone(value);
const shortName = (name: string) => name.split('.').pop()!;
const parameter = (owner: string, path: string) =>
  parameters.find((entry) => entry.owner === owner && entry.path.join('.') === path)!;

const outlines: [string, string][] = [
  ['capsule', 'capsule'],
  ['superellipse', 'LiquidRoundedSuperellipse'],
  ['vertical', 'LiquidRoundedSuperellipse.vertical'],
  ['rectangle', shapeNames.rectangle],
  ['oval', shapeNames.oval],
];
const outlineOf = (shape: LabShape) => (shape.topRadius === undefined ? (shape.shape ?? 'capsule') : 'vertical');

const lensFields = ['pull', 'pullDepth', 'shrink', 'aberration', 'aberrationDepth', 'dispersion'];
const directFields = ['saturation', 'transmissionGamma', 'vibrancy', 'glintStrength', 'contourStrength', 'contourDirectionality', 'bevelShadowStrength'];
const shadowFields = [
  { key: 'shadow.x', label: 'offset.dx', from: -40, to: 40, step: 1, unit: 'px' },
  { key: 'shadow.y', label: 'offset.dy', from: -40, to: 40, step: 1, unit: 'px' },
  { key: 'shadow.blurRadius', label: 'blurRadius', from: 0, to: 80, step: 1, unit: 'px' },
  { key: 'shadow.spreadRadius', label: 'spreadRadius', from: -40, to: 40, step: 1, unit: 'px' },
];

const hints: Record<string, string> = {
  refractionHeight: 'How wide the bent edge is, from the outline inward',
  refractionAmount: 'How far inside itself the glass reads the page at its very edge',
  refractionFitsShape: 'Narrows the bent edge on small shapes',
  blur: 'The sigma of the blur of what the glass shows',
  pull: 'How far outside itself the glass reads at its edge',
  pullDepth: 'How deep the pull reaches from the edge',
  shrink: 'How much smaller the glass shows everything under it',
  aberration: 'How far red and blue part',
  aberrationDepth: 'How deep the parted colors reach from the edge',
  dispersion: 'How differently the edge bends red and blue',
  saturation: 'The saturation of what the glass shows',
  transmissionGamma: 'The gamma each channel is raised to: above 1 is darker',
  vibrancy: 'Lifts the chroma of what the glass shows',
  glintStrength: 'The light on the rim',
  contourStrength: 'The dark line outside the outline',
  contourDirectionality: 'How far that line gathers where the rim is unlit',
  bevelShadowStrength: 'The shadow the rim casts into the glass',
  castsShadow: 'The shadow iOS 27 casts under regular glass',
  lift: 'From resting in its control to held under a finger',
  open: 'From closed to open over the caret',
  blend: 'How far apart two shapes start to reach for each other',
  sliderPosition: 'The Liquid Glass slider in the Settings of iOS 27',
};

export class GlassLab extends HTMLElement {
  #lab: Lab = copyOf(presets[0]!.lab);
  #at = { layer: 0, shape: 0 };
  #zoom = 1;
  #box = { width: 0, height: 0 };
  #module: Module | null = null;
  #stage: LiquidGlassStage | null = null;
  #panes: GlassPane[] = [];
  #painted = 0;
  #own: ImageBitmap | null = null;
  #marks: ReadonlySet<string> = new Set();
  #opened = new Set(['bevel', 'blur', 'face']);
  #frame = 0;
  #saving = 0;
  #written = '';

  async connectedCallback() {
    await this.#load();
    this.#listen();
    this.#build();
    this.#refresh();
    const module = await import('../../../glass-webgl/dist/liquid-glass.js');
    if (!module.isSupported()) return this.toggleAttribute('data-unsupported', true);
    this.#module = module;
    this.#fit();
    const canvas = document.createElement('canvas');
    canvas.setAttribute('aria-hidden', 'true');
    this.#stage = new module.LiquidGlassStage(canvas, { ...this.#view, theme: this.#theme });
    await this.#paint();
    this.#draw();
    this.#stage.render();
    this.#el('.stage').prepend(canvas);
    this.toggleAttribute('data-ready', true);
    this.#refresh();
    setTimeout(() => this.#thumbs(), 200);
  }

  #el<T extends HTMLElement = HTMLElement>(selector: string) {
    return this.querySelector<T>(selector)!;
  }

  get #brightness() {
    return this.#lab.theme.brightness ?? (isDark() ? ('dark' as const) : ('light' as const));
  }

  get #theme() {
    return { ...this.#lab.theme, brightness: this.#brightness };
  }

  get #view() {
    const { width, height } = this.#box;
    return { width: width / this.#zoom, height: height / this.#zoom, devicePixelRatio: (window.devicePixelRatio || 1) * this.#zoom };
  }

  get #layer(): LabLayer | undefined {
    return this.#lab.layers[this.#at.layer];
  }

  get #shape(): LabShape | undefined {
    return this.#layer?.shapes[this.#at.shape];
  }

  async #load() {
    if (!location.hash.startsWith(prefix)) return;
    const lab = await decodeLab(location.hash.slice(prefix.length));
    if (lab) this.#show(lab);
  }

  #show(lab: Lab) {
    this.#lab = copyOf(lab);
    this.#at = { layer: 0, shape: 0 };
    this.#marks = new Set();
    if (this.#stage) {
      this.#fit();
      const { width, height, devicePixelRatio } = this.#view;
      this.#stage.resize(width, height, devicePixelRatio);
    }
  }

  #fit() {
    const box = this.#el('.stage').getBoundingClientRect();
    this.#box = { width: box.width, height: box.height };
    const bounds = boundsOf(this.#lab);
    const across = Math.max(Math.abs(bounds.left), Math.abs(bounds.left + bounds.width)) * 2;
    const down = Math.max(Math.abs(bounds.top), Math.abs(bounds.top + bounds.height)) * 2;
    const room = Math.min((box.width - margin) / Math.max(1, across), (box.height - margin) / Math.max(1, down));
    this.#zoom = Math.max(0.25, Math.min(1, room));
  }

  async #paint() {
    const stage = this.#stage;
    if (!stage) return;
    const { backdrop } = this.#lab;
    const turn = ++this.#painted;
    this.querySelectorAll<HTMLElement>('[data-backdrop]').forEach((button) =>
      button.setAttribute('aria-pressed', String(!this.#own && button.dataset.backdrop === backdrop)),
    );
    this.#el('.own').toggleAttribute('data-on', this.#own !== null);
    if (this.#own) stage.setBackground(this.#own, { fit: 'cover' });
    else if (isPhoto(backdrop)) {
      const image = await photo(backdrop);
      if (turn === this.#painted) stage.setBackground(image, { fit: 'cover' });
    } else {
      const { width, height, devicePixelRatio } = this.#view;
      const page = document.createElement('canvas');
      await draw(backdrop as Drawn, page, width * this.#zoom, height * this.#zoom, devicePixelRatio / this.#zoom);
      if (turn === this.#painted) stage.setBackground(page, { fit: 'fill' });
    }
    stage.requestRender();
  }

  #placed(layer: LabLayer, width: number, height: number) {
    return layer.shapes.map(({ label, ...shape }) => ({ ...shape, x: shape.x + width / 2, y: shape.y + height / 2 }));
  }

  #draw() {
    const stage = this.#stage;
    if (!stage) return;
    const { width, height } = this.#view;
    stage.setTheme(this.#theme);
    this.#lab.layers.forEach((layer, index) => {
      const drawn = { settings: layer.settings, blend: layer.blend, shapes: this.#placed(layer, width, height) };
      if (this.#panes[index]) this.#panes[index].update(drawn);
      else this.#panes.push(stage.add(drawn));
    });
    this.#panes.splice(this.#lab.layers.length).forEach((pane) => pane.remove());
    stage.requestRender();
  }

  /** Everything that follows a value, once a frame. */
  #refresh() {
    if (this.#frame) return;
    this.#frame = requestAnimationFrame(() => {
      this.#frame = 0;
      this.#draw();
      this.#place();
      this.#code();
      this.#cost();
      this.#save();
    });
  }

  /** Everything that follows which shapes there are and which is chosen. */
  #build() {
    const { layers } = this.#lab;
    this.#at.layer = Math.max(0, Math.min(this.#at.layer, layers.length - 1));
    this.#at.shape = Math.max(0, Math.min(this.#at.shape, (this.#layer?.shapes.length ?? 1) - 1));
    this.#el('.grips').innerHTML = layers
      .map((layer, layerAt) =>
        layer.shapes
          .map((_, shapeAt) => {
            const name = `Shape ${shapeAt + 1} of layer ${layerAt + 1}. Move it with the arrow keys, remove it with Delete`;
            return `<button type="button" class="grip" data-at="${layerAt}.${shapeAt}" aria-label="${name}"><span class="label"></span><span class="size"></span></button>`;
          })
          .join(''),
      )
      .join('');
    this.#inspect();
    this.#place();
  }

  #place() {
    const { width, height } = this.#view;
    const grips = this.#el('.grips');
    grips.style.transform = `scale(${this.#zoom})`;
    grips.querySelectorAll<HTMLElement>('.grip').forEach((grip) => {
      const [layerAt, shapeAt] = grip.dataset.at!.split('.').map(Number) as [number, number];
      const shape = this.#lab.layers[layerAt]?.shapes[shapeAt];
      if (!shape) return;
      const radius = { capsule: 9999, oval: 9999, rectangle: shape.radius ?? 0, superellipse: shape.radius ?? 0 }[shape.shape ?? 'capsule'];
      Object.assign(grip.style, {
        transform: `translate(${shape.x + width / 2}px, ${shape.y + height / 2}px)`,
        width: `${shape.width}px`,
        height: `${shape.height}px`,
        borderRadius: shape.shape === 'oval' ? '50%' : shape.topRadius === undefined ? `${radius}px` : `${shape.topRadius}px ${shape.topRadius}px ${shape.bottomRadius}px ${shape.bottomRadius}px`,
      });
      const label = grip.querySelector<HTMLElement>('.label')!;
      label.textContent = shape.label ?? '';
      label.style.color = inkOn(shape, this.#brightness) === 'light' ? '#fff' : '#000';
      label.style.opacity = String(shape.visibility ?? 1);
      grip.classList.toggle('chosen', layerAt === this.#at.layer && shapeAt === this.#at.shape);
      grip.classList.toggle('beside', layerAt === this.#at.layer && shapeAt !== this.#at.shape);
    });
  }

  #tokens() {
    const mark = { layer: this.#at.layer, shape: this.#at.shape, marks: this.#marks };
    return labCode(this.#lab, { brightness: this.#brightness, mark });
  }

  #code() {
    this.#el('pre code').innerHTML = htmlOf(this.#tokens());
  }

  #cost() {
    const target = this.#el('.cost');
    if (!this.#module) return;
    const { width, height } = this.#view;
    const costs = this.#lab.layers.flatMap((layer) => {
      const view = { width, height, devicePixelRatio: countedRatio };
      const plan = this.#module!.glassPlan({ settings: layer.settings, blend: layer.blend, theme: this.#theme, shapes: this.#placed(layer, width, height), view });
      return plan ? [costOf(layer, plan)] : [];
    });
    if (!costs.length) {
      target.innerHTML = '<p>Nothing: there is no glass on the stage.</p>';
      return;
    }
    const layers = costs.map(({ html, tip }, index) => `<li><h3>${costs.length > 1 ? `Layer ${index + 1}` : 'The layer'}</h3><p>${html}</p>${tip ? `<p class="tip">${tip}</p>` : ''}</li>`);
    target.innerHTML = `<p class="total">${totalOf(costs)}</p><ol>${layers.join('')}</ol>`;
  }

  #save() {
    clearTimeout(this.#saving);
    this.#saving = window.setTimeout(() => this.#write(), 250);
  }

  async #write() {
    const text = `${prefix}${await encodeLab(this.#lab)}`;
    if (text === this.#written) return;
    this.#written = text;
    history.replaceState(history.state, '', text);
  }

  #inspect() {
    const layer = this.#layer;
    const shape = this.#shape;
    const many = this.#lab.layers.length > 1;
    const guides = this.#el<HTMLTemplateElement>('template').content;
    const about = (key: string) => guides.querySelector(`[data-about="${key}"]`)!.outerHTML;
    const group = (key: string, title: string, body: string) =>
      `<details data-group="${key}"${this.#opened.has(key) ? ' open' : ''}><summary>${title}</summary><div>${body}${about(key)}</div></details>`;
    const part = (key: string, title: string, note: string, body: string) => `<section><h2>${title}<small>${note}</small></h2>${body}${about(key)}</section>`;
    const parts: string[] = [];
    if (layer && shape) {
      const outline = outlineOf(shape);
      const of = (path: string, value: unknown) => parameterField(parameter('shapes', path), `shapes.${path}`, value);
      const box = (key: 'width' | 'height', to: number) => rangeField({ key: `shapes.${key}`, label: key, from: 24, to, step: 1, unit: 'px' }, shape[key]);
      parts.push(
        part('shape', 'Shape', layer.shapes.length > 1 ? `${this.#at.shape + 1} of ${layer.shapes.length}` : '', [
          selectField({ key: 'shapes.outline', label: 'shape' }, outlines, outline),
          outline === 'superellipse' || outline === 'rectangle' ? of('radius', shape.radius ?? 24) : '',
          outline === 'vertical' ? of('topRadius', shape.topRadius) + of('bottomRadius', shape.bottomRadius) : '',
          box('width', 600),
          box('height', 480),
          toggleField({ key: 'shapes.tinted', label: 'tint' }, shape.tint !== undefined),
          shape.tint ? colorField({ key: 'shapes.tint', label: 'Color' }, shape.tint) : '',
          of('visibility', shape.visibility),
          textField({ key: 'shapes.label', label: 'Text on it' }, shape.label ?? ''),
        ].join('')),
        part('layer', 'Glass of its layer', many ? `${this.#at.layer + 1} of ${this.#lab.layers.length}` : '', [
          selectField({ key: 'look.settings', label: 'settings' }, Object.entries(kinds).map(([kind, name]) => [kind, shortName(name)]), layer.settings.kind),
          this.#settings(layer.settings, group),
          layer.shapes.length > 1 ? parameterField(parameter('look', 'blend'), 'look.blend', layer.blend, hints.blend) : '',
        ].join('')),
      );
    }
    const { theme } = this.#lab;
    const system = (path: string) => parameterField(parameter('theme', path), `theme.${path}`, (theme as Bag)[path], hints[path]);
    parts.push(
      part('system', 'System', 'every layer', [
        choiceField({ key: 'theme.brightness', label: 'brightness' }, [['', 'page'], ['light', 'light'], ['dark', 'dark']], theme.brightness ?? ''),
        system('sliderPosition'),
        system('highContrast'),
        system('reduceTransparency'),
        system('reduceMotion'),
      ].join('')),
    );
    this.#el('.inspector > div').innerHTML = parts.join('');
    for (const [name, off] of [
      ['shape', !layer || layer.shapes.length >= mostShapes],
      ['layer', this.#lab.layers.length >= mostLayers],
      ['double', !shape || layer!.shapes.length >= mostShapes],
      ['remove', !shape],
    ] as const) {
      this.#el<HTMLButtonElement>(`[data-do="${name}"]`).disabled = off;
    }
  }

  #settings(settings: GlassSettings, group: (key: string, title: string, body: string) => string): string {
    const of = (path: string, value: unknown) =>
      parameterField(parameter('settings', path), `settings.${path}`, value, hints[path.split('.').pop()!]);
    switch (settings.kind) {
      case 'regular':
        return of('castsShadow', settings.castsShadow);
      case 'clear':
        return '';
      case 'loupe':
        return of('open', settings.open);
      case 'custom':
        break;
      default:
        return of('lift', settings.lift);
    }
    const { colorModel = { kind: 'regular' }, lens = {}, blur, shadows = [] } = settings;
    const shadow = shadows[0];
    const models = Object.entries(colorModels).map(([kind, name]): [string, string] => [kind, shortName(name)]);
    return [
      group('bevel', 'Refraction', ['refractionHeight', 'refractionAmount', 'refractionFitsShape'].map((key) => of(key, (settings as Bag)[key])).join('')),
      group('blur', 'Blur', toggleField({ key: 'settings.fitted', label: 'as the color model blurs' }, blur == null) + (blur == null ? '' : of('blur', blur))),
      group('face', 'Color', selectField({ key: 'settings.colorModel', label: 'colorModel' }, models, colorModel.kind) +
        (colorModel.kind === 'direct' ? directFields.map((key) => of(`colorModel.${key}`, (colorModel as Bag)[key])).join('') : '')),
      group('lens', 'Lens', lensFields.map((key) => of(`lens.${key}`, (lens as Bag)[key])).join('')),
      group('shadow', 'Shadow', toggleField({ key: 'shadow.on', label: 'shadows' }, shadow !== undefined) +
        (shadow ? colorField({ key: 'shadow.color', label: 'color' }, shadow.color) + shadowFields.map((field) => rangeField(field, ((shadow as unknown as Bag)[field.key.slice(7)] as number | undefined) ?? 0)).join('') : '')),
    ].join('');
  }

  #input(input: HTMLInputElement | HTMLSelectElement) {
    const field = input.closest<HTMLElement>('[data-key]');
    if (!field) return;
    const key = field.dataset.key!;
    const layer = this.#layer;
    const shape = this.#shape;
    let rebuild = false;
    const value =
      input instanceof HTMLInputElement && input.type === 'checkbox' ? input.checked
      : field.querySelector('.tint') ? colorOfField(field)
      : input instanceof HTMLInputElement && input.type === 'range' ? Number(input.value)
      : input.value;
    if (input instanceof HTMLInputElement && input.type === 'range') {
      fillRange(input);
      const output = field.querySelector('output');
      if (output) output.textContent = shownIn({ from: 0, to: 0, step: 0, unit: output.textContent!.endsWith(' px') ? 'px' : undefined }, Number(input.value));
    }
    const [owner, ...path] = key.split('.') as [string, ...string[]];
    if (owner === 'theme') {
      const theme = this.#lab.theme as Bag;
      if (value === '') delete theme[path[0]!];
      else theme[path[0]!] = value;
    } else if (!layer || !shape) {
      return;
    } else if (owner === 'shapes') {
      rebuild = this.#setShape(shape, path[0]!, value);
    } else if (key === 'look.blend') {
      layer.blend = value as number;
    } else if (key === 'look.settings') {
      layer.settings = value === 'custom' ? { kind: 'custom', colorModel: { kind: 'regular' } } : ({ kind: value } as GlassSettings);
      rebuild = true;
    } else {
      rebuild = this.#setSettings(layer, owner, path, value);
    }
    this.#marks = new Set([key]);
    if (rebuild) {
      this.#inspect();
      this.#el(`[data-key="${key}"]`)?.querySelector<HTMLElement>('input, select')?.focus();
    }
    this.#refresh();
  }

  #setShape(shape: LabShape, name: string, value: unknown): boolean {
    if (name === 'outline') {
      const radius = shape.radius ?? shape.topRadius ?? Math.round(Math.min(shape.width, shape.height) / 4);
      delete shape.radius;
      delete shape.topRadius;
      delete shape.bottomRadius;
      shape.shape = value === 'vertical' ? 'superellipse' : (value as LabShape['shape']);
      if (value === 'vertical') Object.assign(shape, { topRadius: radius, bottomRadius: radius });
      else if (value === 'superellipse' || value === 'rectangle') shape.radius = radius;
      return true;
    }
    if (name === 'tinted') {
      if (value) shape.tint = colorOf('#0a84ffcc');
      else delete shape.tint;
      return true;
    }
    if (name === 'width' || name === 'height') {
      const axis = name === 'width' ? 'x' : 'y';
      shape[axis] = Math.round(shape[axis] + (shape[name] - (value as number)) / 2);
    }
    if (name === 'label' && !value) delete shape.label;
    else (shape as unknown as Bag)[name] = value;
    return false;
  }

  #setSettings(layer: LabLayer, owner: string, path: string[], value: unknown): boolean {
    const settings = layer.settings;
    if (settings.kind !== 'custom') {
      (settings as Bag)[path[0]!] = value;
      return false;
    }
    if (owner === 'shadow') {
      if (path[0] === 'on') {
        settings.shadows = value ? [{ color: colorOf('#00000040'), x: 0, y: 12, blurRadius: 28, spreadRadius: 0 }] : [];
        return true;
      }
      settings.shadows = [{ ...settings.shadows![0]!, [path[0]!]: value }];
      return false;
    }
    if (path[0] === 'fitted') {
      if (value) delete settings.blur;
      else settings.blur = 2;
      return true;
    }
    if (path[0] === 'colorModel' && path.length === 1) {
      settings.colorModel = { kind: value as 'regular' };
      return true;
    }
    const target = path.length === 1 ? settings : (((settings as Bag)[path[0]!] ??= {}) as Bag);
    (target as Bag)[path.at(-1)!] = value;
    return false;
  }

  #choose(layer: number, shape: number) {
    if (this.#at.layer === layer && this.#at.shape === shape) return;
    this.#at = { layer, shape };
    this.#marks = new Set();
    this.#inspect();
    this.#refresh();
  }

  #act(what: string, button: HTMLElement) {
    const { layers } = this.#lab;
    const layer = this.#layer;
    const shape = this.#shape;
    if (what === 'layer') {
      const at = layers.length * 18;
      layers.push({ settings: { kind: 'regular' }, blend: 20, shapes: [{ x: at - 110, y: at - 40, width: 220, height: 80, shape: 'capsule' }] });
      this.#at = { layer: layers.length - 1, shape: 0 };
    } else if (what === 'link') {
      this.#write().then(() => navigator.clipboard.writeText(location.href)).then(() => this.#say(button, 'Link copied'));
      return;
    } else if (what === 'code') {
      navigator.clipboard.writeText(`${textOf(this.#tokens())}\n`).then(() => this.#say(button, 'Copied'));
      return;
    } else if (what === 'picture') {
      this.#picture();
      return;
    } else if (!layer || !shape) {
      return;
    } else if (what === 'remove') {
      layer.shapes.splice(this.#at.shape, 1);
      if (!layer.shapes.length) layers.splice(this.#at.layer, 1);
    } else {
      const next = what === 'double' ? copyOf(shape) : { ...copyOf(shape), width: 84, height: 84, shape: 'oval' as const, label: undefined, tint: undefined };
      if (what === 'shape') for (const key of ['label', 'tint', 'radius', 'topRadius', 'bottomRadius'] as const) delete next[key];
      const right = shape.x + shape.width + 12;
      const { width } = this.#view;
      next.x = right + next.width > width / 2 - 8 ? shape.x - next.width - 12 : right;
      next.y = Math.round(shape.y + (shape.height - next.height) / 2);
      if (next.x < -width / 2 + 8) Object.assign(next, { x: shape.x, y: shape.y + shape.height + 12 });
      layer.shapes.push(next);
      this.#at.shape = layer.shapes.length - 1;
    }
    this.#marks = new Set();
    this.#build();
    this.#refresh();
  }

  #say(button: HTMLElement, text: string) {
    const before = (button.dataset.says ??= button.textContent!);
    button.textContent = text;
    setTimeout(() => (button.textContent = before), 1600);
  }

  #picture() {
    const stage = this.#stage;
    if (!stage) return;
    const canvas = document.createElement('canvas');
    [canvas.width, canvas.height] = [stage.canvas.width, stage.canvas.height];
    const paint = canvas.getContext('2d')!;
    stage.render();
    paint.drawImage(stage.canvas, 0, 0);
    const { width, height, devicePixelRatio } = this.#view;
    paint.scale(devicePixelRatio, devicePixelRatio);
    paint.font = '600 17px system-ui';
    paint.textAlign = 'center';
    paint.textBaseline = 'middle';
    for (const shape of this.#lab.layers.flatMap((layer) => layer.shapes)) {
      if (!shape.label) continue;
      paint.fillStyle = inkOn(shape, this.#brightness) === 'light' ? '#fff' : '#000';
      paint.globalAlpha = shape.visibility ?? 1;
      paint.fillText(shape.label, shape.x + width / 2 + shape.width / 2, shape.y + height / 2 + shape.height / 2, shape.width);
    }
    canvas.toBlob((blob) => {
      const link = document.createElement('a');
      link.href = URL.createObjectURL(blob!);
      link.download = 'liquid-glass.png';
      link.click();
      setTimeout(() => URL.revokeObjectURL(link.href), 1000);
    });
  }

  async #take(file: File | undefined | null) {
    if (!file?.type.startsWith('image/')) return this.#tell('That file is not a picture a browser can open.');
    try {
      const picture = await createImageBitmap(file);
      const scale = Math.min(1, 2560 / Math.max(picture.width, picture.height));
      this.#own = scale < 1 ? await createImageBitmap(picture, { resizeWidth: Math.round(picture.width * scale), resizeQuality: 'high' }) : picture;
    } catch {
      return this.#tell('That file is not a picture a browser can open.');
    }
    this.#tell('Your picture stays in this tab. Nothing is uploaded, so a link carries the glass without it.');
    await this.#paint();
  }

  #tell(text: string) {
    this.#el('.told').textContent = text;
  }

  #listen() {
    this.addEventListener('input', (event) => this.#input(event.target as HTMLInputElement));
    this.addEventListener('toggle', (event) => {
      const group = event.target as HTMLDetailsElement;
      if (!group.dataset?.group) return;
      if (group.open) this.#opened.add(group.dataset.group);
      else this.#opened.delete(group.dataset.group);
    }, true);
    this.addEventListener('click', (event) => {
      const button = (event.target as HTMLElement).closest<HTMLElement>('[data-do], [data-preset], [data-backdrop]');
      if (!button) return;
      if (button.dataset.do) return this.#act(button.dataset.do, button);
      this.#own = null;
      this.#tell('');
      if (button.dataset.backdrop) this.#lab.backdrop = button.dataset.backdrop;
      else {
        this.#show(presets[Number(button.dataset.preset)]!.lab);
        this.#build();
      }
      this.#paint();
      this.#refresh();
    });
    const file = this.#el<HTMLInputElement>('.own input');
    file.addEventListener('change', () => this.#take(file.files?.[0]));

    const stage = this.#el('.stage');
    stage.addEventListener('dragover', (event) => {
      event.preventDefault();
      stage.classList.add('over');
    });
    stage.addEventListener('dragleave', () => stage.classList.remove('over'));
    stage.addEventListener('drop', (event) => {
      event.preventDefault();
      stage.classList.remove('over');
      this.#take(event.dataTransfer?.files[0]);
    });

    this.#drag(this.#el('.grips'));
    new ResizeObserver(() => {
      const box = stage.getBoundingClientRect();
      if (!this.#stage || (box.width === this.#box.width && box.height === this.#box.height)) return;
      this.#fit();
      const { width, height, devicePixelRatio } = this.#view;
      this.#stage.resize(width, height, devicePixelRatio);
      this.#paint();
      this.#refresh();
    }).observe(stage);
    new MutationObserver(() => {
      this.#paint();
      this.#refresh();
      this.#thumbs();
    }).observe(document.documentElement, { attributeFilter: ['data-theme'] });
    addEventListener('hashchange', async () => {
      if (location.hash === this.#written) return;
      await this.#load();
      this.#build();
      this.#paint();
      this.#refresh();
    });
  }

  #drag(grips: HTMLElement) {
    let held: { x: number; y: number; shape: LabShape; from: LabShape; sizing: boolean } | null = null;
    const gripAt = (target: EventTarget | null) => (target as HTMLElement).closest<HTMLElement>('.grip');
    const chosenBy = (grip: HTMLElement) => this.#choose(...(grip.dataset.at!.split('.').map(Number) as [number, number]));
    grips.addEventListener('focusin', (event) => {
      const grip = gripAt(event.target);
      if (grip) chosenBy(grip);
    });
    grips.addEventListener('pointerdown', (event) => {
      const grip = gripAt(event.target);
      if (!grip || event.button !== 0) return;
      chosenBy(grip);
      grip.focus({ preventScroll: true });
      grip.setPointerCapture(event.pointerId);
      const shape = this.#shape!;
      held = { x: event.clientX, y: event.clientY, shape, from: { ...shape }, sizing: (event.target as HTMLElement).classList.contains('size') };
      event.preventDefault();
    });
    grips.addEventListener('pointermove', (event) => {
      if (!held) return;
      const [dx, dy] = [(event.clientX - held.x) / this.#zoom, (event.clientY - held.y) / this.#zoom];
      const { shape, from } = held;
      if (held.sizing) {
        shape.width = Math.round(Math.min(600, Math.max(24, from.width + dx)));
        shape.height = Math.round(Math.min(480, Math.max(24, from.height + dy)));
        this.#marks = new Set(['shapes.width', 'shapes.height']);
      } else {
        this.#moveTo(shape, from.x + dx, from.y + dy);
      }
      this.#refresh();
    });
    const release = () => {
      if (held?.sizing) this.#inspect();
      held = null;
    };
    grips.addEventListener('pointerup', release);
    grips.addEventListener('pointercancel', release);
    grips.addEventListener('keydown', (event) => {
      const shape = this.#shape;
      if (!gripAt(event.target) || !shape) return;
      const by = event.shiftKey ? 24 : 4;
      const moves: Record<string, [number, number]> = { ArrowLeft: [-by, 0], ArrowRight: [by, 0], ArrowUp: [0, -by], ArrowDown: [0, by] };
      const move = moves[event.key];
      if (move) this.#moveTo(shape, shape.x + move[0], shape.y + move[1]);
      else if (event.key === 'Delete' || event.key === 'Backspace') {
        this.#act('remove', grips);
        grips.querySelector<HTMLElement>('.chosen')?.focus();
      } else return;
      event.preventDefault();
      this.#refresh();
    });
  }

  #moveTo(shape: LabShape, x: number, y: number) {
    const { width, height } = this.#view;
    const kept = 20;
    shape.x = Math.round(Math.min(width / 2 - kept, Math.max(kept - width / 2 - shape.width, x)));
    shape.y = Math.round(Math.min(height / 2 - kept, Math.max(kept - height / 2 - shape.height, y)));
  }

  async #thumbs() {
    if (!this.#module) return;
    const canvas = document.createElement('canvas');
    const [width, height] = [360, 172];
    const stage = new this.#module.LiquidGlassStage(canvas, { width, height, devicePixelRatio: 1 });
    const page = document.createElement('canvas');
    const brightness = isDark() ? 'dark' : 'light';
    for (const button of this.querySelectorAll<HTMLElement>('[data-preset]')) {
      const { lab } = presets[Number(button.dataset.preset)]!;
      const bounds = boundsOf(lab);
      const scale = Math.min(width / (bounds.width + 40), height / (bounds.height + 40));
      const view = { width: width / scale, height: height / scale };
      stage.resize(view.width, view.height, scale);
      stage.setTheme({ brightness, ...lab.theme });
      if (isPhoto(lab.backdrop)) {
        const image = this.#el<HTMLImageElement>(`[data-backdrop="${lab.backdrop}"] img`);
        await image.decode();
        stage.setBackground(image, { fit: 'cover' });
      } else {
        await draw(lab.backdrop as Drawn, page, view.width, view.height, scale);
        stage.setBackground(page, { fit: 'fill' });
      }
      [...stage.panes].forEach((pane) => pane.remove());
      const middle = { x: view.width / 2 - bounds.left - bounds.width / 2, y: view.height / 2 - bounds.top - bounds.height / 2 };
      for (const layer of lab.layers) {
        const shapes = layer.shapes.map(({ label, ...shape }) => ({ ...shape, x: shape.x + middle.x, y: shape.y + middle.y }));
        stage.add({ settings: layer.settings, blend: layer.blend, shapes });
      }
      await stage.whenReady();
      stage.render();
      const shown = button.querySelector('canvas')!;
      [shown.width, shown.height] = [width, height];
      shown.getContext('2d')!.drawImage(canvas, 0, 0);
    }
    stage.dispose();
  }
}
