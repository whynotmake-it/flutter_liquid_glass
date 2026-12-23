import type { Color, GlassColorModel, GlassLens, GlassSettings, GlassShadow, GlassShape, GlassTheme } from '../../../glass-webgl/src/liquid-glass.js';
import { call, hex, list, name, number, word } from './code.ts';
import type { Arg, Code } from './code.ts';
import { colorModels, kinds, shapeNames } from './parameters.ts';
import type { Look, Parameter } from './parameters.ts';

/** The paths of the values to mark, as `settings.lens.pull`. */
export type Marks = ReadonlySet<string>;
const none: Marks = new Set();

const arg = (label: string, value: Code, marks: Marks, path: string): Arg => ({ label, value, mark: marks.has(path) });
const bool = (value: boolean) => word(String(value));

function numbers<T extends object>(bag: T, defaults: { [K in keyof T]?: number | null }, marks: Marks, path: string): (Arg | false)[] {
  return (Object.keys(defaults) as (keyof T & string)[]).map((key) => {
    const value = bag[key] as number | null | undefined;
    const marked = marks.has(`${path}.${key}`);
    if (value == null || (value === defaults[key] && !marked)) return false;
    return arg(key, number(value), marks, `${path}.${key}`);
  });
}

export function colorCode(color: Color): Code {
  const [r, g, b, a] = color.map((part) => Math.round(part * 255).toString(16).padStart(2, '0').toUpperCase());
  return call('Color', [{ value: hex(`0x${a}${r}${g}${b}`) }]);
}

function lensCode(lens: GlassLens, marks: Marks): Code {
  const zero = { pull: 0, pullDepth: 0, shrink: 0, aberration: 0, aberrationDepth: 0, dispersion: 0 };
  return call('LiquidGlassLens', numbers(lens, zero, marks, 'settings.lens'));
}

function colorModelCode(model: GlassColorModel, marks: Marks): Code {
  if (model.kind !== 'direct') return call(colorModels[model.kind]);
  const defaults = {
    saturation: 1,
    transmissionGamma: 1,
    vibrancy: 0,
    glintStrength: null,
    contourStrength: null,
    contourDirectionality: null,
    bevelShadowStrength: null,
  };
  return call(colorModels.direct, numbers(model, defaults, marks, 'settings.colorModel'));
}

function shadowCode({ color, x = 0, y = 0, ...rest }: GlassShadow): Code {
  return call('LiquidGlassShadow', [
    { label: 'color', value: colorCode(color) },
    (x !== 0 || y !== 0) && { label: 'offset', value: call('Offset', [{ value: number(x) }, { value: number(y) }]) },
    ...numbers(rest, { blurRadius: 0, spreadRadius: 0 }, none, ''),
  ]);
}

export function settingsCode(settings: GlassSettings, marks: Marks = none): Code {
  const at = 'settings';
  switch (settings.kind) {
    case 'regular': {
      const casts = settings.castsShadow ?? true;
      const path = `${at}.castsShadow`;
      return call(kinds.regular, [(!casts || marks.has(path)) && arg('castsShadow', bool(casts), marks, path)]);
    }
    case 'clear':
      return call(kinds.clear);
    case 'loupe':
      return call(kinds.loupe, [arg('open', number(settings.open ?? 1), marks, `${at}.open`)]);
    case 'custom': {
      const { colorModel = { kind: 'regular' }, refractionFitsShape: fits = true, lens, blur, shadows = [] } = settings;
      const fitsPath = `${at}.refractionFitsShape`;
      const lensArg = lens && lensCode(lens, marks);
      return call(kinds.custom, [
        arg('colorModel', colorModelCode(colorModel, marks), marks, `${at}.colorModel`),
        ...numbers(settings, { refractionHeight: 20, refractionAmount: 60 }, marks, at),
        (!fits || marks.has(fitsPath)) && arg('refractionFitsShape', bool(fits), marks, fitsPath),
        lensArg && lensArg.is === 'call' && lensArg.args.length > 0 && { label: 'lens', value: lensArg },
        blur != null && arg('blur', number(blur), marks, `${at}.blur`),
        shadows.length > 0 && { label: 'shadows', value: list(shadows.map(shadowCode)) },
      ]);
    }
    default:
      return call(kinds[settings.kind], [arg('lift', number(settings.lift ?? 1), marks, `${at}.lift`)]);
  }
}

export function shapeCode(shape: GlassShape, marks: Marks = none): Code {
  const { shape: kind = 'capsule', radius = 0, topRadius, bottomRadius } = shape;
  const at = 'shapes';
  if (kind === 'capsule') return name(shapeNames.capsule);
  if (kind === 'oval') return call(shapeNames.oval);
  if (kind === 'superellipse' && (topRadius !== undefined || bottomRadius !== undefined)) {
    return call('LiquidRoundedSuperellipse.vertical', [
      arg('top', number(topRadius ?? radius), marks, `${at}.topRadius`),
      arg('bottom', number(bottomRadius ?? radius), marks, `${at}.bottomRadius`),
    ]);
  }
  return call(shapeNames[kind], [arg('radius', number(radius), marks, `${at}.radius`)]);
}

export function themeCode(theme: GlassTheme, marks: Marks = none): Code {
  const at = 'theme';
  const flag = (key: 'highContrast' | 'reduceTransparency' | 'reduceMotion') => {
    const value = theme[key] ?? false;
    return (value || marks.has(`${at}.${key}`)) && arg(key, bool(value), marks, `${at}.${key}`);
  };
  return call('LiquidGlassThemeData', [
    theme.brightness && arg('brightness', name(`Brightness.${theme.brightness}`), marks, `${at}.brightness`),
    flag('highContrast'),
    ...numbers(theme, { sliderPosition: 0 }, marks, at),
    flag('reduceTransparency'),
    flag('reduceMotion'),
  ]);
}

const child = name('child', false);

/** The constructors that hold the values `varied`, one snippet each. */
export function variedCode(look: Look, varied: readonly Parameter[]): Code[] {
  const marks: Marks = new Set(varied.map(({ owner, path }) => [owner, ...path].join('.')));
  const owners = new Set(varied.map(({ owner, path }) => (owner === 'look' ? path[0]! : owner)));
  const has = (key: string) => marks.has(`shapes.${key}`);
  const shape = look.shapes[0]!;
  const snippets: Code[] = [];
  if (owners.has('theme')) snippets.push(themeCode(look.theme, marks));
  if (owners.has('settings')) snippets.push(settingsCode(look.settings, marks));
  if (owners.has('blend')) {
    snippets.push(call('LiquidGlassBlendGroup', [arg('blend', number(look.blend), marks, 'look.blend'), { label: 'child', value: child }]));
  }
  if (owners.has('shapes')) {
    const outline = shapeCode(shape, marks);
    const sized = has('width') || has('height');
    const boxed = sized
      ? call('SizedBox', [
          arg('width', number(shape.width), marks, 'shapes.width'),
          arg('height', number(shape.height), marks, 'shapes.height'),
        ])
      : child;
    const tint = shape.tint && arg('tint', colorCode(shape.tint), marks, 'shapes.tint');
    const outlined = { label: 'shape', value: outline, mark: has('shape') };
    if (has('visibility')) {
      snippets.push(call('LiquidGlassShapeFrame', [outlined, tint, arg('visibility', number(shape.visibility ?? 1), marks, 'shapes.visibility')]));
    } else if (sized || has('tint')) {
      snippets.push(call('LiquidGlass', [outlined, tint, { label: 'child', value: boxed }]));
    } else {
      snippets.push(outline);
    }
  }
  return snippets;
}
