import type { Color, GlassColorModel, GlassSettings, GlassShape, GlassTheme } from '../../../glass-webgl/src/liquid-glass.js';

export type Look = {
  settings: GlassSettings;
  shapes: GlassShape[];
  blend: number;
  theme: GlassTheme;
};

type Owner = 'settings' | 'shapes' | 'theme' | 'look';
type Range = { from: number; to: number; step: number; unit?: string; start: number };
type Choice = { options: { label: string; value: unknown }[]; start: unknown };
type Toggle = { toggle: true; start: boolean };
export type Parameter = { owner: Owner; path: string[]; name: string } & (Range | Choice | Toggle | { color: true });

const px = (from: number, to: number, start: number, step = 1): Range => ({ from, to, step, unit: 'px', start });
const share = (to = 1, start = 0, step = 0.05): Range => ({ from: 0, to, step, start });
const toggle = (start: boolean): Toggle => ({ toggle: true, start });

export const colorModels = {
  regular: 'LiquidGlassColorModel.ios27Regular',
  clear: 'LiquidGlassColorModel.ios27Clear',
  lens: 'LiquidGlassColorModel.ios27Lens',
  smallLens: 'LiquidGlassColorModel.ios27SmallLens',
  direct: 'LiquidGlassColorModel.direct',
} satisfies Record<GlassColorModel['kind'], string>;

export const kinds = {
  regular: 'LiquidGlassSettings.ios27Regular',
  clear: 'LiquidGlassSettings.ios27Clear',
  lens: 'LiquidGlassSettings.ios27Lens',
  switchThumb: 'LiquidGlassSettings.ios27SwitchThumb',
  sliderThumb: 'LiquidGlassSettings.ios27SliderThumb',
  loupe: 'LiquidGlassSettings.ios27Loupe',
  custom: 'LiquidGlassSettings.custom',
} satisfies Record<GlassSettings['kind'], string>;

export const shapeNames = {
  capsule: 'LiquidRoundedSuperellipse.capsule',
  superellipse: 'LiquidRoundedSuperellipse',
  rectangle: 'LiquidRoundedRectangle',
  oval: 'LiquidOval',
} satisfies Record<NonNullable<GlassShape['shape']>, string>;

const optionsOf = (names: Record<string, string>, wrap: (key: string) => unknown = (key) => key) =>
  Object.entries(names).map(([key, name]) => ({ label: name.split('.').pop()!, value: wrap(key) }));

const table: Record<Owner, Record<string, Range | Choice | Toggle | { color: true }>> = {
  settings: {
    refractionHeight: px(0, 60, 20),
    refractionAmount: px(0, 120, 60),
    refractionFitsShape: toggle(true),
    blur: px(0, 24, 0, 0.5),
    castsShadow: toggle(true),
    lift: share(1, 1, 0.01),
    open: share(1, 1, 0.01),
    'lens.pull': px(0, 40, 0),
    'lens.pullDepth': px(0, 80, 0),
    'lens.shrink': share(0.75, 0, 0.01),
    'lens.aberration': px(0, 20, 0, 0.5),
    'lens.aberrationDepth': px(0, 60, 0),
    'lens.dispersion': { from: -1, to: 1, step: 0.05, start: 0 },
    colorModel: { options: optionsOf(colorModels, (kind) => ({ kind })), start: { kind: 'regular' } },
    'colorModel.saturation': share(2, 1),
    'colorModel.transmissionGamma': { from: 0.3, to: 3, step: 0.05, start: 1 },
    'colorModel.vibrancy': share(1, 0),
    'colorModel.glintStrength': share(2, 0.6),
    'colorModel.contourStrength': share(1, 0.43, 0.01),
    'colorModel.contourDirectionality': share(1, 0.77, 0.01),
    'colorModel.bevelShadowStrength': share(1, 0.04, 0.01),
  },
  shapes: {
    shape: { options: optionsOf(shapeNames), start: 'capsule' },
    radius: px(0, 80, 24),
    topRadius: px(0, 80, 24),
    bottomRadius: px(0, 80, 24),
    width: px(24, 360, 200),
    height: px(24, 240, 96),
    tint: { color: true },
    visibility: share(1, 1, 0.01),
  },
  theme: {
    brightness: { options: [{ label: 'light', value: 'light' }, { label: 'dark', value: 'dark' }], start: 'light' },
    sliderPosition: share(),
    highContrast: toggle(false),
    reduceTransparency: toggle(false),
    reduceMotion: toggle(false),
  },
  look: {
    blend: px(0, 80, 20),
    settings: { options: optionsOf(kinds, (kind) => ({ kind })), start: { kind: 'regular' } },
  },
};

export const parameters: Parameter[] = (Object.keys(table) as Owner[]).flatMap((owner) =>
  Object.entries(table[owner]).map(([key, limits]) => ({ owner, path: key.split('.'), name: key.split('.').pop()!, ...limits })),
);

export const parameterOf = (of: string) =>
  parameters.find((entry) => entry.path.join('.') === of && entry.owner === 'look') ??
  parameters.find((entry) => entry.path.join('.') === of) ??
  parameters.find((entry) => entry.name === of);

type Bag = Record<string, unknown>;

function write(target: Bag, path: string[], value: unknown): Bag {
  const [head, ...rest] = path;
  return { ...target, [head!]: rest.length ? write((target[head!] ?? {}) as Bag, rest, value) : value };
}

const read = (target: unknown, path: string[]) =>
  path.reduce<unknown>((at, key) => (at as Bag | undefined)?.[key], target);

export function valueOf(look: Look, { owner, path }: Parameter): unknown {
  return read(owner === 'look' ? look : owner === 'shapes' ? look.shapes[0] : look[owner], path);
}

export function withValue(look: Look, { owner, path }: Parameter, value: unknown): Look {
  if (owner === 'look') return write(look, path, value) as Look;
  if (owner === 'shapes') return { ...look, shapes: look.shapes.map((shape) => write(shape as Bag, path, value) as unknown as GlassShape) };
  return { ...look, [owner]: write(look[owner] as Bag, path, value) };
}

export function colorOf(css: string): Color {
  const digits = css.replace('#', '');
  const at = (index: number) => parseInt(digits.slice(index * 2, index * 2 + 2) || 'ff', 16) / 255;
  return [at(0), at(1), at(2), at(3)];
}
