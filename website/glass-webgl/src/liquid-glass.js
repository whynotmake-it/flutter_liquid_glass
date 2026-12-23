import { maxShapes, plan } from './laws.js';
import { shaders } from './shaders.js';

export { maxShapes };

const RAMP_FILL = 128;
const RAMP_RUN = 64;
const TILE = 16;
const HELD_SHADOWS = 24;
const HELD_PLANS = 4;
const HELD_FRAMES = 60;

const pixelVertex = `#version 300 es
in vec2 corner;
uniform vec4 uRect;
uniform vec2 uTarget;
out highp vec2 _fragCoord;
void main() {
  highp vec2 at = uRect.xy + corner * uRect.zw;
  _fragCoord = at;
  gl_Position = vec4(at / uTarget * 2.0 - 1.0, 0.0, 1.0);
}`;

const tileVertex = `#version 300 es
in vec2 corner;
uniform vec4 uRect;
uniform vec2 uTarget;
uniform vec4 uTileRamp;
uniform vec4 uTileValue;
flat out highp vec4 vRamp;
flat out highp vec4 vValue;
void main() {
  vRamp = uTileRamp;
  vValue = uTileValue;
  gl_Position = vec4((uRect.xy + corner * uRect.zw) / uTarget * 2.0 - 1.0, 0.0, 1.0);
}`;

const backgroundFragment = `#version 300 es
precision highp float;
in vec2 _fragCoord;
uniform vec4 uImageRect;
uniform sampler2D uImage;
out vec4 color;
void main() {
  vec4 image = texture(uImage, (_fragCoord - uImageRect.xy) / uImageRect.zw);
  color = vec4(image.rgb, 1.0);
}`;

const screenFragment = `#version 300 es
precision highp float;
in vec2 _fragCoord;
uniform sampler2D uImage;
out vec4 color;
void main() {
  ivec2 size = textureSize(uImage, 0);
  ivec2 at = ivec2(_fragCoord);
  color = vec4(texelFetch(uImage, ivec2(at.x, size.y - 1 - at.y), 0).rgb, 1.0);
}`;

const copyFragment = `#version 300 es
precision highp float;
in vec2 _fragCoord;
uniform vec2 uOrigin;
uniform vec4 uHeld;
uniform int uShare;
uniform sampler2D uScene;
out vec4 color;
void main() {
  ivec2 texel = ivec2(_fragCoord);
  if (_fragCoord.x > uHeld.x || _fragCoord.y > uHeld.y) {
    color = vec4(0.0);
    return;
  }
  ivec2 first = ivec2(uOrigin) + texel * uShare;
  ivec2 last = textureSize(uScene, 0) - 1;
  vec4 sum = vec4(0.0);
  for (int y = 0; y < uShare; y++) {
    for (int x = 0; x < uShare; x++) {
      sum += texelFetch(uScene, clamp(first + ivec2(x, y), ivec2(0), last), 0);
    }
  }
  color = sum / float(uShare * uShare);
}`;

const blurFragment = `#version 300 es
precision highp float;
in vec2 _fragCoord;
uniform vec2 uStep;
uniform float uSigma;
uniform float uReach;
uniform sampler2D uImage;
out vec4 color;
void main() {
  vec2 texel = 1.0 / vec2(textureSize(uImage, 0));
  int reach = int(ceil(uReach));
  vec4 sum = texture(uImage, _fragCoord * texel);
  float total = 1.0;
  for (int i = 1; i <= reach; i++) {
    float weight = exp(-0.5 * float(i * i) / (uSigma * uSigma));
    vec2 off = uStep * float(i);
    sum += weight * (texture(uImage, (_fragCoord + off) * texel) +
        texture(uImage, (_fragCoord - off) * texel));
    total += 2.0 * weight;
  }
  color = sum / total;
}`;

const tileShaders = {
  0: 'tile_shapes_fragment',
  1: 'tile_shapes_tint_fragment',
  3: 'tile_shapes_looks_fragment',
};

const own = {
  background: backgroundFragment,
  screen: screenFragment,
  copy: copyFragment,
  blur: blurFragment,
};

let rareLoading;
let rareShaders;

function loadRare() {
  rareLoading ??= import('./shaders-rare.js').then((module) => {
    rareShaders = module.shaders;
  });
  return rareLoading;
}

function programsOf(drawn) {
  return [
    drawn.program,
    ...drawn.copy.passes.map((pass) => pass.program),
    ...(drawn.atlas ? [tileShaders[drawn.atlas.looks]] : []),
  ];
}

const awaitsShaders = (drawn) =>
  !rareShaders && programsOf(drawn).some((name) => !(name in shaders));

export function isSupported() {
  if (typeof document === 'undefined') return false;
  const gl = document.createElement('canvas').getContext('webgl2');
  const supported =
    gl != null &&
    (gl.getExtension('EXT_color_buffer_float') != null ||
      gl.getExtension('EXT_color_buffer_half_float') != null);
  gl?.getExtension('WEBGL_lose_context')?.loseContext();
  return supported;
}

let warned = false;

function atMost(shapes) {
  if (shapes.length <= maxShapes) return shapes;
  if (!warned) {
    warned = true;
    console.warn(
      `Glass of ${shapes.length} shapes: one draw takes ${maxShapes}, the others are left out.`,
    );
  }
  return shapes.slice(0, maxShapes);
}

export function glassPlan(request) {
  return (
    plan(JSON.stringify({ ...request, shapes: atMost(request.shapes) })) ?? null
  );
}

export class GlassPane {
  #stage;
  #plans = new Map();

  constructor(stage, options) {
    this.#stage = stage;
    this.settings = options.settings ?? { kind: 'regular' };
    this.shapes = options.shapes ?? [];
    this.blend = options.blend ?? 0;
    this.theme = options.theme ?? null;
    this.visible = options.visible ?? true;
  }

  update(changes) {
    for (const name of ['settings', 'shapes', 'blend', 'theme', 'visible']) {
      if (name in changes) this[name] = changes[name];
    }
    this.#stage.requestRender();
    return this;
  }

  moveBy(dx, dy) {
    return this.update({
      shapes: this.shapes.map((shape) => ({
        ...shape,
        x: shape.x + dx,
        y: shape.y + dy,
      })),
    });
  }

  contains(x, y) {
    return this.shapes.some(
      (shape) =>
        x >= shape.x &&
        y >= shape.y &&
        x <= shape.x + shape.width &&
        y <= shape.y + shape.height,
    );
  }

  remove() {
    this.#stage.remove(this);
  }

  planOn(view, theme) {
    const key = JSON.stringify({
      settings: this.settings,
      theme: { ...theme, ...this.theme },
      shapes: atMost(this.shapes),
      blend: this.blend,
      view,
    });
    const held = this.#plans.get(key);
    if (held !== undefined) return held;
    const made = plan(key) ?? null;
    if (this.#plans.size >= HELD_PLANS) {
      this.#plans.delete(this.#plans.keys().next().value);
    }
    this.#plans.set(key, made);
    return made;
  }
}

export class LiquidGlassStage {
  #gl;
  #programs = new Map();
  #targets = new Map();
  #shadows = new Map();
  #samplers;
  #corner;
  #image = null;
  #imageSize = [1, 1];
  #source = null;
  #sourceDirty = false;
  #live = false;
  #frame = 0;
  #disposed = false;
  #uniformBlock;
  #stats = { frames: 0, passes: 0 };

  constructor(canvas, options = {}) {
    this.canvas = canvas;
    this.panes = [];
    this.theme = options.theme ?? { brightness: 'light' };
    this.fit = options.fit ?? 'cover';
    this.devicePixelRatio =
      options.devicePixelRatio ?? globalThis.devicePixelRatio ?? 1;
    const gl = canvas.getContext('webgl2', {
      alpha: false,
      antialias: false,
      depth: false,
      stencil: false,
      preserveDrawingBuffer: options.preserveDrawingBuffer ?? false,
      powerPreference: 'high-performance',
    });
    if (!gl) throw new Error('Liquid glass needs WebGL 2.');
    this.#gl = gl;
    this.#setUp();
    this.resize(
      options.width ?? canvas.clientWidth,
      options.height ?? canvas.clientHeight,
    );
    canvas.addEventListener('webglcontextlost', (event) => {
      event.preventDefault();
    });
    canvas.addEventListener('webglcontextrestored', () => {
      this.#programs.clear();
      this.#targets.clear();
      this.#shadows.clear();
      this.#image = null;
      this.#uniformBlock = null;
      this.#setUp();
      this.#sourceDirty = true;
      this.requestRender();
    });
    if (options.background) this.setBackground(options.background, options);
  }

  get stats() {
    return this.#stats;
  }

  resize(width, height, devicePixelRatio = this.devicePixelRatio) {
    this.width = Math.max(1, width);
    this.height = Math.max(1, height);
    this.devicePixelRatio = devicePixelRatio;
    const pixelWidth = Math.max(1, Math.round(this.width * devicePixelRatio));
    const pixelHeight = Math.max(1, Math.round(this.height * devicePixelRatio));
    if (
      this.canvas.width !== pixelWidth ||
      this.canvas.height !== pixelHeight
    ) {
      this.canvas.width = pixelWidth;
      this.canvas.height = pixelHeight;
    }
    this.requestRender();
  }

  setBackground(source, { fit = this.fit, live } = {}) {
    this.#source = source;
    this.fit = fit;
    this.#sourceDirty = true;
    this.#live =
      live ??
      (typeof HTMLVideoElement !== 'undefined' &&
        source instanceof HTMLVideoElement);
    this.requestRender();
  }

  refreshBackground() {
    this.#sourceDirty = true;
    this.requestRender();
  }

  setTheme(theme) {
    this.theme = theme;
    this.requestRender();
  }

  add(options) {
    const pane = new GlassPane(this, options);
    this.panes.push(pane);
    this.requestRender();
    return pane;
  }

  remove(pane) {
    this.panes = this.panes.filter((other) => other !== pane);
    this.requestRender();
  }

  paneAt(x, y) {
    return this.panes.findLast((pane) => pane.visible && pane.contains(x, y));
  }

  requestRender() {
    if (this.#frame || this.#disposed) return;
    this.#frame = requestAnimationFrame(() => {
      this.#frame = 0;
      this.render();
      if (this.#live) {
        this.#sourceDirty = true;
        this.requestRender();
      }
    });
  }

  async whenReady() {
    const view = this.#view;
    const drawn = this.panes
      .filter((pane) => pane.visible && pane.shapes.length > 0)
      .map((pane) => pane.planOn(view, this.theme));
    if (drawn.some((plan) => plan && awaitsShaders(plan))) await loadRare();
  }

  dispose() {
    this.#disposed = true;
    cancelAnimationFrame(this.#frame);
    this.#gl.getExtension('WEBGL_lose_context')?.loseContext();
  }

  render() {
    const gl = this.#gl;
    if (this.#disposed || gl.isContextLost()) return;
    if (this.#sourceDirty) this.#upload();
    const { width, height } = this.canvas;
    this.#stats = { frames: this.#stats.frames + 1, passes: 0 };
    const scene = this.#target('scene', width, height, gl.RGBA8);
    gl.disable(gl.BLEND);
    this.#into(scene);
    gl.clearColor(1, 1, 1, 1);
    gl.clear(gl.COLOR_BUFFER_BIT);
    if (this.#image) this.#drawBackground(scene);

    const view = this.#view;
    for (const pane of this.panes) {
      if (!pane.visible || pane.shapes.length === 0) continue;
      const drawn = pane.planOn(view, this.theme);
      if (drawn) this.#drawPane(drawn, scene);
    }

    gl.disable(gl.BLEND);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.viewport(0, 0, width, height);
    this.#draw('screen', [0, 0, width, height], [width, height], {
      images: { uImage: scene.texture },
    });
    this.#releaseUnused();
  }

  get #view() {
    return {
      width: this.canvas.width / this.devicePixelRatio,
      height: this.canvas.height / this.devicePixelRatio,
      devicePixelRatio: this.devicePixelRatio,
    };
  }

  #setUp() {
    const gl = this.#gl;
    if (
      !gl.getExtension('EXT_color_buffer_float') &&
      !gl.getExtension('EXT_color_buffer_half_float')
    ) {
      throw new Error('Liquid glass needs half float render targets.');
    }
    this.#corner = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, this.#corner);
    gl.bufferData(
      gl.ARRAY_BUFFER,
      new Float32Array([0, 0, 1, 0, 0, 1, 1, 1]),
      gl.STATIC_DRAW,
    );
    const sampler = (filter, wrap) => {
      const made = gl.createSampler();
      gl.samplerParameteri(made, gl.TEXTURE_MIN_FILTER, filter);
      gl.samplerParameteri(made, gl.TEXTURE_MAG_FILTER, filter);
      gl.samplerParameteri(made, gl.TEXTURE_WRAP_S, wrap);
      gl.samplerParameteri(made, gl.TEXTURE_WRAP_T, wrap);
      return made;
    };
    this.#samplers = {
      linear: sampler(gl.LINEAR, gl.CLAMP_TO_EDGE),
      nearest: sampler(gl.NEAREST, gl.CLAMP_TO_EDGE),
      mirror: sampler(gl.LINEAR, gl.MIRRORED_REPEAT),
    };
  }

  #upload() {
    const gl = this.#gl;
    const source = this.#source;
    if (!source) return;
    const width = source.videoWidth ?? source.naturalWidth ?? source.width;
    const height = source.videoHeight ?? source.naturalHeight ?? source.height;
    if (!width || !height) return;
    this.#sourceDirty = false;
    const sized =
      this.#image && this.#imageSize[0] === width && this.#imageSize[1] === height;
    if (!sized) {
      if (this.#image) gl.deleteTexture(this.#image);
      this.#image = gl.createTexture();
      this.#imageSize = [width, height];
    }
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, this.#image);
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);
    if (sized) {
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, source);
    } else {
      gl.texImage2D(
        gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, source,
      );
    }
    gl.generateMipmap(gl.TEXTURE_2D);
    gl.texParameteri(
      gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR,
    );
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  }

  #drawBackground(scene) {
    const { width, height } = scene;
    const [imageWidth, imageHeight] = this.#imageSize;
    let rect = [0, 0, width, height];
    if (this.fit !== 'fill') {
      const across = width / imageWidth;
      const down = height / imageHeight;
      const scale =
        this.fit === 'contain' ? Math.min(across, down) : Math.max(across, down);
      const w = imageWidth * scale;
      const h = imageHeight * scale;
      rect = [(width - w) / 2, (height - h) / 2, w, h];
    }
    this.#draw('background', [0, 0, width, height], [width, height], {
      values: { uImageRect: rect },
      images: { uImage: this.#image },
      samplers: { uImage: null },
    });
  }

  #drawPane(drawn, scene) {
    const gl = this.#gl;
    if (awaitsShaders(drawn)) {
      loadRare().then(() => this.requestRender());
      return;
    }
    gl.disable(gl.BLEND);
    const atlas = drawn.atlas ? this.#drawAtlas(drawn.atlas) : null;
    const copy = this.#drawCopy(drawn.copy, scene);

    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    const fades = drawn.shadows.some((shadow) => shadow.visibility < 1);
    const castShadows = () => {
      for (const shadow of drawn.shadows) this.#drawShadow(shadow, scene, fades);
    };
    if (!fades) castShadows();
    this.#into(scene);
    this.#draw(drawn.program, drawn.rect, [scene.width, scene.height], {
      values: drawn.uniforms,
      images: {
        uBackgroundTexture: copy,
        uAtlas: atlas?.textures[0],
        uAtlasTable: atlas?.textures[0],
        uLookTint: atlas?.textures[1],
        uLookResponse: atlas?.textures[2],
        uLookWeights: atlas?.textures[3],
      },
      samplers: { uAtlasTable: this.#samplers.nearest },
    });
    if (fades) castShadows();
  }

  #drawCopy(copy, scene) {
    const gl = this.#gl;
    const { textureWidth: width, textureHeight: height } = copy;
    let [from, to] = ['copy-a', 'copy-b'].map((name) =>
      this.#target(name, width, height, gl.RGBA8),
    );
    this.#into(from);
    this.#draw('copy', [0, 0, width, height], [width, height], {
      values: {
        uOrigin: [copy.box[0], copy.box[1]],
        uHeld: [copy.width, copy.height, 0, 0],
        uShare: copy.share,
      },
      images: { uScene: scene.texture },
    });
    const pass = (name, options) => {
      this.#into(to);
      this.#draw(name, [0, 0, width, height], [width, height], options);
      [from, to] = [to, from];
    };
    if (copy.blurSigma > 0) {
      for (const step of [[1, 0], [0, 1]]) {
        pass('blur', {
          values: {
            uStep: step,
            uSigma: copy.blurSigma,
            uReach: copy.blurReach,
          },
          images: { uImage: from.texture },
          samplers: { uImage: this.#samplers.mirror },
        });
      }
    }
    for (const { program, uniforms } of copy.passes) {
      pass(program, { values: uniforms, images: { uCopy: from.texture } });
    }
    return from.texture;
  }

  #drawAtlas(atlas) {
    const gl = this.#gl;
    const name = tileShaders[atlas.looks];
    const { textureWidth: width, textureHeight: height } = atlas;
    const target = this.#target(
      `atlas-${atlas.looks}`, width, height, gl.RGBA16F, atlas.looks + 1,
    );
    this.#into(target);
    this.#bindShapes(name, atlas.block);
    const quad = (rect, uTileRamp, uTileValue) =>
      this.#draw(name, rect, [width, height], {
        values: { uTileRamp, uTileValue },
      });
    quad(
      [0, 0, atlas.width, atlas.height],
      [RAMP_RUN, atlas.shapes, 0, 0],
      [0, 0, 1, atlas.reach],
    );
    quad(
      [0, atlas.height, atlas.columns, atlas.rows],
      [RAMP_FILL, 0, -1, atlas.height],
      [0, 0, 1, 0],
    );
    return target;
  }

  #bindShapes(name, block) {
    const gl = this.#gl;
    const { program } = this.#program(name);
    const index = gl.getUniformBlockIndex(program, 'GeometryUniforms');
    if (index === gl.INVALID_INDEX) {
      throw new Error(`${name} has no GeometryUniforms block.`);
    }
    if (!this.#uniformBlock) {
      const names = Object.keys(block);
      const members = gl.getUniformIndices(
        program, names.map((member) => `GeometryUniforms.${member}[0]`),
      );
      const offsets = gl.getActiveUniforms(program, members, gl.UNIFORM_OFFSET);
      this.#uniformBlock = {
        buffer: gl.createBuffer(),
        floats: new Float32Array(
          gl.getActiveUniformBlockParameter(
            program, index, gl.UNIFORM_BLOCK_DATA_SIZE,
          ) / 4,
        ),
        offsets: names.map((member, i) => [member, offsets[i] / 4]),
      };
    }
    const { buffer, floats, offsets } = this.#uniformBlock;
    for (const [member, at] of offsets) floats.set(block[member], at);
    gl.uniformBlockBinding(program, index, 0);
    gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, buffer);
    gl.bufferData(gl.UNIFORM_BUFFER, floats, gl.DYNAMIC_DRAW);
  }

  #drawShadow(shadow, scene, cuts) {
    if (shadow.color[3] <= 0) return;
    const gl = this.#gl;
    const mask = this.#shadowMask(shadow);
    const [left, top, width, height] = shadow.rect;
    const rect = [
      left + width / 2 - mask.width / mask.scale / 2,
      top + height / 2 - mask.height / mask.scale / 2,
      mask.width / mask.scale,
      mask.height / mask.scale,
    ];
    gl.enable(gl.BLEND);
    this.#into(scene);
    const { center, ...outline } = shadow.cut;
    this.#draw('shape_shadow', rect, [scene.width, scene.height], {
      values: {
        ...outline,
        uCenter: center,
        uMaskRect: rect,
        uColor: shadow.color,
        uBody: cuts ? shadow.visibility : 0,
      },
      images: { uMask: mask.texture },
    });
  }

  #shadowMask({ rect: [, , width, height], sigma, outline }) {
    const gl = this.#gl;
    const key = `${width.toFixed(2)},${height.toFixed(2)},${sigma.toFixed(3)},${outline.uShapeData.join()},${outline.uRseData.join()}`;
    const held = this.#shadows.get(key);
    if (held) {
      this.#shadows.delete(key);
      this.#shadows.set(key, held);
      return held;
    }
    const scale = 1 / Math.max(1, 2 ** Math.floor(Math.log2(sigma / 4)));
    const room = sigma * 3 + 2;
    const maskWidth = Math.ceil((width + room * 2) * scale);
    const maskHeight = Math.ceil((height + room * 2) * scale);
    let [from, to] = [0, 1].map(() =>
      this.#makeTarget(maskWidth, maskHeight, gl.R8),
    );
    gl.disable(gl.BLEND);
    this.#into(from);
    this.#draw(
      'shape_mask',
      [0, 0, maskWidth, maskHeight],
      [maskWidth, maskHeight],
      {
        values: {
          ...outline,
          uCenter: [maskWidth / 2, maskHeight / 2],
          uScale: 1 / scale,
        },
      },
    );
    for (const step of [[1, 0], [0, 1]]) {
      this.#into(to);
      this.#draw('blur', [0, 0, maskWidth, maskHeight], [maskWidth, maskHeight], {
        values: {
          uStep: step,
          uSigma: sigma * scale,
          uReach: sigma * scale * 3,
        },
        images: { uImage: from.texture },
      });
      [from, to] = [to, from];
    }
    this.#release(to);
    const mask = { ...from, scale };
    this.#shadows.set(key, mask);
    if (this.#shadows.size > HELD_SHADOWS) {
      const [oldest, value] = this.#shadows.entries().next().value;
      this.#shadows.delete(oldest);
      this.#release(value);
    }
    return mask;
  }

  #program(name) {
    const held = this.#programs.get(name);
    if (held) return held;
    const gl = this.#gl;
    const fragment = own[name] ?? shaders[name] ?? rareShaders?.[name];
    if (!fragment) throw new Error(`No shader is built for ${name}.`);
    const program = gl.createProgram();
    for (const [type, text] of [
      [gl.VERTEX_SHADER, name.startsWith('tile_') ? tileVertex : pixelVertex],
      [gl.FRAGMENT_SHADER, fragment],
    ]) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, text);
      gl.compileShader(shader);
      gl.attachShader(program, shader);
      gl.deleteShader(shader);
    }
    gl.bindAttribLocation(program, 0, 'corner');
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
      const logs = gl
        .getAttachedShaders(program)
        .map((shader) => gl.getShaderInfoLog(shader));
      throw new Error(
        `${name}: ${gl.getProgramInfoLog(program)} ${logs.join(' ')}`,
      );
    }
    const uniforms = new Map();
    const count = gl.getProgramParameter(program, gl.ACTIVE_UNIFORMS);
    const setters = {
      [gl.FLOAT]: [1, 'uniform1fv'],
      [gl.FLOAT_VEC2]: [2, 'uniform2fv'],
      [gl.FLOAT_VEC3]: [3, 'uniform3fv'],
      [gl.FLOAT_VEC4]: [4, 'uniform4fv'],
    };
    let unit = 0;
    for (let i = 0; i < count; i++) {
      const { name: declared, type, size } = gl.getActiveUniform(program, i);
      const location = gl.getUniformLocation(program, declared);
      if (!location) continue;
      const uniform = { location, name: declared.replace('[0]', '') };
      if (type === gl.SAMPLER_2D) {
        uniform.unit = unit++;
      } else if (type === gl.INT) {
        uniform.int = true;
      } else {
        const [length, setter] = setters[type];
        Object.assign(uniform, { length: length * size, setter });
      }
      uniforms.set(uniform.name, uniform);
    }
    const made = { program, uniforms };
    this.#programs.set(name, made);
    return made;
  }

  #draw(name, rect, target, { values = {}, images = {}, samplers = {} } = {}) {
    const gl = this.#gl;
    const { program, uniforms } = this.#program(name);
    gl.useProgram(program);
    for (const uniform of uniforms.values()) {
      if (uniform.unit !== undefined) {
        const image = images[uniform.name];
        if (!image) throw new Error(`${name} reads no ${uniform.name}.`);
        gl.activeTexture(gl.TEXTURE0 + uniform.unit);
        gl.bindTexture(gl.TEXTURE_2D, image);
        const sampler = samplers[uniform.name];
        gl.bindSampler(
          uniform.unit, sampler === undefined ? this.#samplers.linear : sampler,
        );
        gl.uniform1i(uniform.location, uniform.unit);
        continue;
      }
      const value =
        uniform.name === 'uRect' ? rect
        : uniform.name === 'uTarget' ? target
        : values[uniform.name];
      if (value === undefined) {
        if (uniform.name === 'uGlows') continue;
        throw new Error(`${name} is given no ${uniform.name}.`);
      }
      if (uniform.int) {
        gl.uniform1i(uniform.location, value);
      } else {
        const floats = typeof value === 'number' ? [value] : value;
        if (floats.length < uniform.length) {
          throw new Error(
            `${name} takes ${uniform.length} floats of ${uniform.name}, ` +
              `not ${floats.length}.`,
          );
        }
        gl[uniform.setter](
          uniform.location,
          floats.length > uniform.length
            ? floats.slice(0, uniform.length)
            : floats,
        );
      }
    }
    gl.bindBuffer(gl.ARRAY_BUFFER, this.#corner);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    this.#stats.passes++;
  }

  #into({ framebuffer, width, height }) {
    const gl = this.#gl;
    gl.bindFramebuffer(gl.FRAMEBUFFER, framebuffer);
    gl.viewport(0, 0, width, height);
  }

  #target(name, width, height, format, attachments = 1) {
    const key = `${name},${width},${height}`;
    let held = this.#targets.get(key);
    if (!held) {
      held = this.#makeTarget(width, height, format, attachments);
      this.#targets.set(key, held);
    }
    held.usedAt = this.#stats.frames;
    return held;
  }

  #releaseUnused() {
    for (const [key, target] of this.#targets) {
      if (this.#stats.frames - target.usedAt <= HELD_FRAMES) continue;
      this.#targets.delete(key);
      this.#release(target);
    }
  }

  #makeTarget(width, height, format, attachments = 1) {
    const gl = this.#gl;
    const framebuffer = gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER, framebuffer);
    const textures = [];
    gl.activeTexture(gl.TEXTURE0);
    for (let i = 0; i < attachments; i++) {
      const texture = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, texture);
      gl.texStorage2D(gl.TEXTURE_2D, 1, format, width, height);
      gl.framebufferTexture2D(
        gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, texture, 0,
      );
      textures.push(texture);
    }
    gl.drawBuffers(textures.map((_, i) => gl.COLOR_ATTACHMENT0 + i));
    const status = gl.checkFramebufferStatus(gl.FRAMEBUFFER);
    if (status !== gl.FRAMEBUFFER_COMPLETE) {
      throw new Error(`A ${width} x ${height} target is not complete: ${status}`);
    }
    return { framebuffer, textures, texture: textures[0], width, height };
  }

  #release({ framebuffer, textures }) {
    this.#gl.deleteFramebuffer(framebuffer);
    for (const texture of textures) this.#gl.deleteTexture(texture);
  }
}
