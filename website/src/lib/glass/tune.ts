import type { GlassSettings, GlassShape, GlassTheme } from '../../../glass-webgl/src/liquid-glass.js';
import { colorOf, parameterOf, valueOf, withValue } from './parameters.ts';
import type { Look, Parameter } from './parameters.ts';

export type Vary =
  | string
  | {
      of: string;
      label?: string;
      from?: number;
      to?: number;
      step?: number;
      options?: readonly (string | { label: string; value: unknown })[];
    };

/** A shape placed by its middle, `x` and `y` from the middle of the figure. */
export type PlacedShape = Omit<GlassShape, 'x' | 'y' | 'width' | 'height' | 'tint'> &
  Partial<Pick<GlassShape, 'x' | 'y' | 'width' | 'height'>> & { tint?: GlassShape['tint'] | string };

export type Control = Parameter & { label: string };
export type Tuning = { look: Look; controls: Control[] };

/** The characters a line of a figure's code has room for. */
export const tuneWidth = 48;

const kindFor: Record<string, GlassSettings> = {
  castsShadow: { kind: 'regular' },
  lift: { kind: 'lens' },
  open: { kind: 'loupe' },
  colorModel: { kind: 'custom', colorModel: { kind: 'direct' } },
};
const kindsWith: Record<string, GlassSettings['kind'][]> = {
  castsShadow: ['regular'],
  lift: ['lens', 'switchThumb', 'sliderThumb'],
  open: ['loupe'],
};

function controlOf(vary: Vary): Control {
  const { of, label, options, from, to, step } = typeof vary === 'string' ? ({ of: vary } as Exclude<Vary, string>) : vary;
  const found = parameterOf(of);
  if (!found) throw new Error(`<Tune> cannot vary "${of}": it is not in src/lib/glass/parameters.ts`);
  const named = { ...found, label: label ?? found.name };
  if (options) {
    const { owner, path, name } = named;
    const known = 'options' in found ? found.options : [];
    const choices = options.map((option) => {
      if (typeof option !== 'string') return option;
      const match = known.find((entry) => entry.label === option);
      if (known.length && !match) throw new Error(`<Tune> "${of}" has no option "${option}": ${known.map((entry) => entry.label).join(', ')}`);
      return match ?? { label: option, value: option };
    });
    return { owner, path, name, label: named.label, options: choices, start: choices[0]?.value };
  }
  if (!('from' in named)) return named;
  const limits = { from: from ?? named.from, to: to ?? named.to, step: step ?? named.step };
  return { ...named, ...limits, start: Math.min(limits.to, Math.max(limits.from, named.start)) };
}

const rounded = new Set(['radius', 'topRadius', 'bottomRadius']);

export function tuningOf(props: {
  settings?: GlassSettings;
  shapes: readonly PlacedShape[];
  blend?: number;
  theme?: GlassTheme;
  vary: readonly Vary[];
}): Tuning {
  const controls = props.vary.map(controlOf);
  const inSettings = controls.filter((control) => control.owner === 'settings').map((control) => control.path);
  const needs = inSettings.map((path) => (path[0] === 'colorModel' && path.length === 1 ? undefined : kindFor[path[0]!]));
  const settings =
    props.settings ?? needs.find((kind) => kind !== undefined) ?? (inSettings.length ? { kind: 'custom' as const } : { kind: 'regular' as const });
  for (const path of inSettings) {
    const kinds = kindsWith[path[0]!] ?? ['custom'];
    if (!kinds.includes(settings.kind)) throw new Error(`<Tune> varies ${path.join('.')}, which ${settings.kind} glass does not have`);
    if (path[0] === 'colorModel' && path.length > 1 && (settings.kind !== 'custom' || settings.colorModel?.kind !== 'direct')) {
      throw new Error(`<Tune> varies ${path.join('.')}, which needs colorModel: { kind: 'direct' }`);
    }
  }
  const cornered = controls.some((control) => control.owner === 'shapes' && rounded.has(control.name));
  const gap = 24;
  const sized = props.shapes.map((shape) => ({ width: 220, height: 96, ...shape }));
  const span = sized.reduce((sum, shape) => sum + shape.width + gap, -gap);
  let left = -span / 2;
  const shapes = sized.map((shape): GlassShape => {
    const x = shape.x ?? left + shape.width / 2;
    left += shape.width + gap;
    return {
      shape: cornered ? 'superellipse' : 'capsule',
      ...(cornered ? { radius: 24 } : {}),
      ...shape,
      x,
      y: shape.y ?? 0,
      tint: typeof shape.tint === 'string' ? colorOf(shape.tint) : shape.tint,
    };
  });
  let look: Look = { settings, shapes, blend: props.blend ?? 20, theme: props.theme ?? {} };
  for (const control of controls) {
    if (valueOf(look, control) !== undefined) continue;
    look = withValue(look, control, 'color' in control ? colorOf('#ff9500b3') : control.start);
  }
  return { look, controls };
}

/** The look a control sets, where the kind of glass it picks keeps what the others say. */
export function lookWith({ look, controls }: Tuning, control: Control, value: unknown): Look {
  let next = withValue(look, control, value);
  if (control.owner !== 'look' || control.path[0] !== 'settings') return next;
  for (const other of controls) {
    if (other.owner !== 'settings' || !(kindsWith[other.path[0]!] ?? ['custom']).includes(next.settings.kind)) continue;
    next = withValue(next, other, valueOf(look, other) ?? ('start' in other ? other.start : undefined));
  }
  return next;
}

export const shown = (control: Control, value: unknown) =>
  'unit' in control && control.unit ? `${value} ${control.unit}` : String(value);
