export type Color = readonly [r: number, g: number, b: number, a: number];

export interface GlassTheme {
  brightness?: 'light' | 'dark';
  highContrast?: boolean;
  sliderPosition?: number;
  reduceTransparency?: boolean;
  reduceMotion?: boolean;
}

export type GlassColorModel =
  | { kind: 'regular' | 'clear' | 'lens' | 'smallLens' }
  | {
      kind: 'direct';
      saturation?: number;
      transmissionGamma?: number;
      vibrancy?: number;
      glintStrength?: number;
      contourStrength?: number;
      contourDirectionality?: number;
      bevelShadowStrength?: number;
    };

export interface GlassLens {
  pull?: number;
  pullDepth?: number;
  shrink?: number;
  aberration?: number;
  aberrationDepth?: number;
  dispersion?: number;
}

export interface GlassShadow {
  color: Color;
  x?: number;
  y?: number;
  blurRadius?: number;
  spreadRadius?: number;
}

export type GlassSettings =
  | { kind: 'regular'; castsShadow?: boolean }
  | { kind: 'clear' }
  | { kind: 'lens' | 'switchThumb' | 'sliderThumb'; lift?: number }
  | { kind: 'loupe'; open?: number }
  | {
      kind: 'custom';
      colorModel?: GlassColorModel;
      refractionHeight?: number;
      refractionAmount?: number;
      refractionFitsShape?: boolean;
      lens?: GlassLens;
      blur?: number | null;
      shadows?: readonly GlassShadow[];
    };

export interface GlassShape {
  x: number;
  y: number;
  width: number;
  height: number;
  shape?: 'capsule' | 'oval' | 'superellipse' | 'rectangle';
  radius?: number;
  topRadius?: number;
  bottomRadius?: number;
  tint?: Color;
  visibility?: number;
}

export interface GlassPaneOptions {
  settings?: GlassSettings;
  shapes?: readonly GlassShape[];
  blend?: number;
  theme?: GlassTheme | null;
  visible?: boolean;
}

export type GlassBackground =
  | HTMLImageElement
  | HTMLCanvasElement
  | HTMLVideoElement
  | ImageBitmap
  | OffscreenCanvas;

export interface GlassStageOptions {
  width?: number;
  height?: number;
  devicePixelRatio?: number;
  theme?: GlassTheme;
  background?: GlassBackground;
  fit?: 'cover' | 'contain' | 'fill';
  live?: boolean;
  preserveDrawingBuffer?: boolean;
}

export class GlassPane {
  private constructor();
  settings: GlassSettings;
  shapes: readonly GlassShape[];
  blend: number;
  theme: GlassTheme | null;
  visible: boolean;
  update(changes: GlassPaneOptions): this;
  moveBy(dx: number, dy: number): this;
  contains(x: number, y: number): boolean;
  remove(): void;
}

export class LiquidGlassStage {
  constructor(canvas: HTMLCanvasElement, options?: GlassStageOptions);
  readonly canvas: HTMLCanvasElement;
  readonly panes: readonly GlassPane[];
  readonly theme: GlassTheme;
  readonly width: number;
  readonly height: number;
  readonly devicePixelRatio: number;
  readonly stats: { frames: number; passes: number };
  add(options: GlassPaneOptions): GlassPane;
  remove(pane: GlassPane): void;
  paneAt(x: number, y: number): GlassPane | undefined;
  setBackground(
    source: GlassBackground,
    options?: { fit?: 'cover' | 'contain' | 'fill'; live?: boolean },
  ): void;
  refreshBackground(): void;
  setTheme(theme: GlassTheme): void;
  resize(width: number, height: number, devicePixelRatio?: number): void;
  requestRender(): void;
  render(): void;
  /** Completes once the shaders the panes need have loaded; `render` leaves a pane out until then. */
  whenReady(): Promise<void>;
  dispose(): void;
}

export interface GlassPlan {
  copy: {
    box: [number, number, number, number];
    share: number;
    width: number;
    height: number;
    textureWidth: number;
    textureHeight: number;
    blurSigma: number;
    blurReach: number;
    passes: { program: string; uniforms: Record<string, Float32Array> }[];
  };
  atlas: null | {
    width: number;
    height: number;
    columns: number;
    rows: number;
    textureWidth: number;
    textureHeight: number;
    looks: 0 | 1 | 3;
    shapes: number;
    reach: number;
    block: Record<string, Float32Array>;
  };
  shadows: {
    color: Color;
    rect: [number, number, number, number];
    sigma: number;
    visibility: number;
    outline: Record<string, Float32Array>;
    cut: Record<string, Float32Array>;
  }[];
  program: string;
  uniforms: Record<string, Float32Array>;
  rect: [number, number, number, number];
}

export function glassPlan(request: {
  settings?: GlassSettings;
  theme?: GlassTheme;
  shapes: readonly GlassShape[];
  blend?: number;
  view: { width: number; height: number; devicePixelRatio: number };
}): GlassPlan | null;

/** How many shapes one pane draws; the renderer holds the same limit for one spot of the screen. */
export const maxShapes: number;

export function isSupported(): boolean;
