import type { Color, GlassColorModel, GlassSettings, GlassShadow, GlassShape, GlassTheme } from '../../../glass-webgl/src/liquid-glass.js';
import { call, hex, layOut, list, name, number, string, tokensOf } from './code.ts';
import type { Arg, Code, Token } from './code.ts';
import { colorCode, settingsCode, shapeCode, themeCode } from './dart.ts';
import type { Marks } from './dart.ts';
import { colorModels, colorOf, kinds, parameters, shapeNames } from './parameters.ts';

export type LabShape = GlassShape & { label?: string };
export type LabLayer = { settings: GlassSettings; blend: number; shapes: LabShape[] };
/** What stands on the stage of the lab; shapes lie from the stage's middle. */
export type Lab = { backdrop: string; theme: GlassTheme; layers: LabLayer[] };

export const backdrops = ['bloom', 'aurora', 'coast', 'city', 'alpine', 'dunes', 'grid', 'type'] as const;
export const mostLayers = 6;
/** As many as the renderer draws in one spot (`geometryMaxShapesPerDraw`). */
export const mostShapes = 16;

export function boundsOf(lab: Lab) {
  const shapes = lab.layers.flatMap((layer) => layer.shapes);
  if (!shapes.length) return { left: 0, top: 0, width: 0, height: 0 };
  const left = Math.min(...shapes.map((shape) => shape.x));
  const top = Math.min(...shapes.map((shape) => shape.y));
  return {
    left,
    top,
    width: Math.max(...shapes.map((shape) => shape.x + shape.width)) - left,
    height: Math.max(...shapes.map((shape) => shape.y + shape.height)) - top,
  };
}

/** The color a label is readable in on `shape`. */
export function inkOn(shape: GlassShape, brightness: 'light' | 'dark'): 'light' | 'dark' {
  const [r, g, b, a] = shape.tint ?? [0, 0, 0, 0];
  if (a < 0.45) return brightness === 'dark' ? 'light' : 'dark';
  return 0.299 * r + 0.587 * g + 0.114 * b > 0.62 ? 'dark' : 'light';
}

export type Mark = { layer: number; shape: number; marks: Marks };
type Look = { brightness: 'light' | 'dark'; mark?: Mark };
const none: Marks = new Set();

const sizeOf = (width: number, height: number): Arg[] => [
  { label: 'width', value: number(width) },
  { label: 'height', value: number(height) },
];

function contentCode(shape: LabShape, look: Look, box: Arg[] | null): Code {
  if (!shape.label) return box ? call('SizedBox', box) : call('SizedBox.expand');
  const style = call('TextStyle', [
    { label: 'color', value: call('Color', [{ value: hex(inkOn(shape, look.brightness) === 'light' ? '0xFFFFFFFF' : '0xFF000000') }]) },
    { label: 'fontSize', value: number(17) },
    { label: 'fontWeight', value: name('FontWeight.w600') },
  ]);
  const text = call('Center', [{ label: 'child', value: call('Text', [{ value: string(shape.label) }, { label: 'style', value: style }]) }]);
  return box ? call('SizedBox', [...box, { label: 'child', value: text }]) : text;
}

function glassCode(shape: LabShape, look: Look, marks: Marks, alone: boolean): Code {
  const box = alone
    ? sizeOf(shape.width, shape.height).map((arg) => ({ ...arg, mark: marks.has(`shapes.${arg.label}`) }))
    : null;
  const glass = call('LiquidGlass', [
    { label: 'shape', value: shapeCode(shape, marks), mark: marks.has('shapes.shape') },
    shape.tint && { label: 'tint', value: colorCode(shape.tint), mark: marks.has('shapes.tint') },
    { label: 'child', value: contentCode(shape, look, box) },
  ]);
  if (shape.visibility === undefined || shape.visibility >= 1) return glass;
  return call('LiquidGlassVisibility', [
    { label: 'visibility', value: number(shape.visibility), mark: marks.has('shapes.visibility') },
    { label: 'child', value: glass },
  ]);
}

export function sceneCode(lab: Lab, look: Look): Code {
  const bounds = boundsOf(lab);
  const alone = lab.layers.length === 1 && lab.layers[0]!.shapes.length === 1;
  const layers = lab.layers.map((layer, at) => {
    const marksOf = (shape: number) => (look.mark?.layer === at && look.mark.shape === shape ? look.mark.marks : none);
    const marks = look.mark?.layer === at ? look.mark.marks : none;
    const placed = layer.shapes.map((shape, index) => {
      const own = marksOf(index);
      if (alone) return glassCode(shape, look, own, true);
      return call('Positioned', [
        { label: 'left', value: number(shape.x - bounds.left) },
        { label: 'top', value: number(shape.y - bounds.top) },
        ...sizeOf(shape.width, shape.height).map((arg) => ({ ...arg, mark: own.has(`shapes.${arg.label}`) })),
        { label: 'child', value: glassCode(shape, look, own, false) },
      ]);
    });
    const stack = alone ? placed[0]! : call('Stack', [{ label: 'children', value: list(placed) }]);
    const child =
      layer.shapes.length > 1
        ? call('LiquidGlassBlendGroup', [
            { label: 'blend', value: number(layer.blend), mark: marks.has('look.blend') },
            { label: 'child', value: stack },
          ])
        : stack;
    return call('LiquidGlassLayer', [
      { label: 'settings', value: settingsCode(layer.settings, marks), mark: marks.has('look.settings') },
      { label: 'child', value: child },
    ]);
  });
  const glass = layers.length === 1 ? layers[0]! : call('Stack', [{ label: 'children', value: list(layers) }]);
  const boxed = alone ? glass : call('SizedBox', [...sizeOf(bounds.width, bounds.height), { label: 'child', value: glass }]);
  const theme = themeCode(lab.theme, look.mark?.marks);
  if (theme.is !== 'call' || theme.args.length === 0) return boxed;
  return call('LiquidGlassTheme', [
    { label: 'data', value: theme },
    { label: 'child', value: boxed },
  ]);
}

/** The Dart file that draws what stands on the stage. */
export function labCode(lab: Lab, look: Look, className = 'MyGlass'): Token[] {
  const renderer = lab.layers.length ? "import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';\n" : '';
  const head = `import 'package:flutter/widgets.dart';
${renderer}
class ${className} extends StatelessWidget {
  const ${className}({super.key});

  @override
  Widget build(BuildContext context) {
    return `;
  const body = lab.layers.length
    ? layOut(sceneCode(lab, look), { constant: true, indent: 4, column: 11, after: 1 })
    : layOut(call('SizedBox.shrink'), { constant: true });
  return [...tokensOf(head), ...body, ...tokensOf(`;
  }
}`)];
}

type Bag = Record<string, unknown>;
const isBag = (value: unknown): value is Bag => typeof value === 'object' && value !== null && !Array.isArray(value);

const short = (key: string, value: unknown) =>
  (key === 'tint' || key === 'color') && Array.isArray(value)
    ? value.map((part: number) => Math.round(part * 255).toString(16).padStart(2, '0')).join('')
    : value;

async function through(bytes: Uint8Array, by: CompressionStream | DecompressionStream, most: number): Promise<Uint8Array> {
  const reader = new Blob([bytes as BlobPart]).stream().pipeThrough(by as ReadableWritablePair<Uint8Array, Uint8Array>).getReader();
  const parts: Uint8Array[] = [];
  let size = 0;
  for (let next = await reader.read(); !next.done; next = await reader.read()) {
    size += next.value.length;
    if (size > most) throw new RangeError('The link holds too much');
    parts.push(next.value);
  }
  const all = new Uint8Array(size);
  parts.reduce((at, part) => (all.set(part, at), at + part.length), 0);
  return all;
}

/** The lab as the short text a link carries. */
export async function encodeLab(lab: Lab): Promise<string> {
  const packed = await through(new TextEncoder().encode(JSON.stringify(lab, short)), new CompressionStream('deflate-raw'), 1 << 16);
  return btoa(String.fromCharCode(...packed)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export async function decodeLab(text: string): Promise<Lab | null> {
  try {
    const bytes = Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), (letter) => letter.charCodeAt(0));
    const json = new TextDecoder().decode(await through(bytes, new DecompressionStream('deflate-raw'), 1 << 18));
    return labOf(JSON.parse(json));
  } catch {
    return null;
  }
}

const within = (value: unknown, from: number, to: number) =>
  typeof value === 'number' && Number.isFinite(value) ? Math.min(to, Math.max(from, value)) : undefined;
const oneOf = <T extends string>(value: unknown, names: Record<T, unknown>) =>
  typeof value === 'string' && Object.hasOwn(names, value) ? (value as T) : undefined;
const colorIn = (value: unknown): Color | undefined =>
  typeof value === 'string' && /^[0-9a-f]{8}$/i.test(value) ? colorOf(value) : undefined;

/** The fields of `bag` that `src/lib/glass/parameters.ts` knows under `under`, each within its range. */
function known(bag: Bag, owner: string, under: string[] = []): Bag {
  const out: Bag = {};
  for (const parameter of parameters) {
    if (parameter.owner !== owner || parameter.path.length !== under.length + 1) continue;
    if (under.some((part, at) => parameter.path[at] !== part)) continue;
    const value = bag[parameter.name];
    const kept =
      'from' in parameter ? within(value, parameter.from, parameter.to) : 'toggle' in parameter && typeof value === 'boolean' ? value : undefined;
    if (kept !== undefined) out[parameter.name] = kept;
  }
  return out;
}

function pick(bag: Bag, names: string[]): Bag {
  return Object.fromEntries(names.filter((key) => key in bag).map((key) => [key, bag[key]]));
}

const fieldsOf: Record<GlassSettings['kind'], string[]> = {
  regular: ['castsShadow'],
  clear: [],
  lens: ['lift'],
  switchThumb: ['lift'],
  sliderThumb: ['lift'],
  loupe: ['open'],
  custom: ['refractionHeight', 'refractionAmount', 'refractionFitsShape', 'blur'],
};

function settingsOf(value: unknown): GlassSettings {
  const bag = isBag(value) ? value : {};
  const kind = oneOf(bag.kind, kinds) ?? 'regular';
  const settings: Bag = { kind, ...pick(known(bag, 'settings'), fieldsOf[kind]) };
  if (kind !== 'custom') return settings as GlassSettings;
  const model = isBag(bag.colorModel) ? bag.colorModel : {};
  const face = oneOf(model.kind, colorModels) ?? 'regular';
  settings.colorModel = { kind: face, ...(face === 'direct' ? known(model, 'settings', ['colorModel']) : {}) } as GlassColorModel;
  if (isBag(bag.lens)) settings.lens = known(bag.lens, 'settings', ['lens']);
  if (Array.isArray(bag.shadows)) {
    settings.shadows = bag.shadows.slice(0, 4).filter(isBag).map((shadow): GlassShadow => ({
      color: colorIn(shadow.color) ?? [0, 0, 0, 1],
      x: within(shadow.x, -80, 80) ?? 0,
      y: within(shadow.y, -80, 80) ?? 0,
      blurRadius: within(shadow.blurRadius, 0, 120) ?? 0,
      spreadRadius: within(shadow.spreadRadius, -40, 40) ?? 0,
    }));
  }
  return settings as GlassSettings;
}

function shapeOf(value: Bag): LabShape {
  const shape: Bag = {
    x: Math.round(within(value.x, -4000, 4000) ?? 0),
    y: Math.round(within(value.y, -4000, 4000) ?? 0),
    width: Math.round(within(value.width, 16, 1200) ?? 160),
    height: Math.round(within(value.height, 16, 1200) ?? 80),
    shape: oneOf(value.shape, shapeNames) ?? 'capsule',
    ...pick(known(value, 'shapes'), ['radius', 'topRadius', 'bottomRadius', 'visibility']),
  };
  const tint = colorIn(value.tint);
  if (tint) shape.tint = tint;
  if (typeof value.label === 'string' && value.label) shape.label = value.label.replace(/[\u0000-\u001f\u007f]/g, ' ').slice(0, 40);
  return shape as unknown as LabShape;
}

/** Whatever a link held, as a lab the stage can draw. */
export function labOf(value: unknown): Lab {
  const bag = isBag(value) ? value : {};
  const theme = isBag(bag.theme) ? bag.theme : {};
  const brightness = oneOf(theme.brightness, { light: 0, dark: 0 });
  const layers = (Array.isArray(bag.layers) ? bag.layers : [])
    .filter(isBag)
    .slice(0, mostLayers)
    .map((layer): LabLayer => ({
      settings: settingsOf(layer.settings),
      blend: within(layer.blend, 0, 80) ?? 20,
      shapes: (Array.isArray(layer.shapes) ? layer.shapes : []).filter(isBag).slice(0, mostShapes).map(shapeOf),
    }))
    .filter((layer) => layer.shapes.length > 0);
  return {
    backdrop: backdrops.find((name) => name === bag.backdrop) ?? 'aurora',
    theme: { ...(brightness ? { brightness } : {}), ...known(theme, 'theme') },
    layers,
  };
}
