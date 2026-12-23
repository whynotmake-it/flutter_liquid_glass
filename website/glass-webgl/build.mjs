import { execFileSync } from 'node:child_process';
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  renameSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { gzipSync } from 'node:zlib';

const root = dirname(fileURLToPath(import.meta.url));
const renderer = join(root, '../../packages/liquid_glass_renderer');
const library = join(renderer, 'lib/assets/shaders');
const work = join(root, '.build');
const dist = join(root, 'dist');
const made = join(work, 'dist');

const finals = [
  'liquid_glass_final_render',
  'liquid_glass_final_render_shape',
];
const rare = [
  'liquid_glass_final_render_material',
  'liquid_glass_final_render_tint',
  'liquid_glass_final_render_tint_direct',
  'liquid_glass_final_render_tint_recipe',
  'copy_levels_rows',
  'copy_levels_fill_rows',
  'copy_levels_fill_rows_cover',
];
const levels = ['copy_levels', 'copy_levels_cover'];

function fail(message) {
  throw new Error(`glass-webgl: ${message}`);
}

function flutterRoot() {
  if (process.env.FLUTTER_ROOT) return process.env.FLUTTER_ROOT;
  const version = execFileSync('flutter', ['--version', '--machine'], {
    encoding: 'utf8',
  });
  return JSON.parse(version.slice(version.indexOf('{'))).flutterRoot;
}

const sdk = flutterRoot();
const host = { darwin: 'darwin-x64', linux: 'linux-x64', win32: 'windows-x64' }[
  process.platform
];
const engine = join(sdk, 'bin/cache/artifacts/engine', host);
const executable = process.platform === 'win32' ? '.exe' : '';
const flutterBinary = join(
  sdk,
  'bin',
  process.platform === 'win32' ? 'flutter.bat' : 'flutter',
);

function impellerc(source, stage) {
  const name = source.split(/[\\/]/).at(-1).replace(/\.\w+$/, '');
  const out = join(work, `${name}.glsl`);
  execFileSync(
    join(engine, `impellerc${executable}`),
    [
      ...(stage === 'runtime'
        ? ['--runtime-stage-gles3']
        : ['--opengl-es', '--gles-language-version=300']),
      `--input=${source}`,
      '--input-type=frag',
      `--sl=${out}`,
      `--spirv=${join(work, `${name}.spv`)}`,
      `--reflection-json=${join(work, `${name}.json`)}`,
      `--include=${library}`,
      `--include=${join(library, 'gpu')}`,
      `--include=${join(engine, 'shader_lib')}`,
    ],
    { stdio: ['ignore', 'inherit', 'inherit'] },
  );
  const text = readFileSync(out, 'utf8');
  if (!text.startsWith('#version 300 es')) {
    fail(`${name} did not compile to GLSL ES 3.00`);
  }
  return [name, text];
}

const components = { float: 1, vec2: 2, vec3: 3, vec4: 4 };

function uniformsOf(text) {
  const found = {};
  const declaration = /^uniform (?:highp |mediump |lowp )?(\w+) (\w+)(?:\[(\d+)\])?;/gm;
  for (const [, type, name, count] of text.matchAll(declaration)) {
    found[name] =
      type === 'sampler2D' ? 'sampler' : components[type] * Number(count ?? 1);
    if (!found[name]) fail(`uniform ${name} has the unknown type ${type}`);
  }
  return found;
}

function squeezed(text) {
  return text
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line !== '')
    .map((line) => (line.startsWith('#') ? `\n${line}\n` : line))
    .join('')
    .replace(/\n+/g, '\n')
    .replace(/ ?([=+\-*/<>?:,;(){}]|&&|\|\||[<>=!]=) ?/g, '$1')
    .replace(/(\d)\.0(?=[^\d])/g, '$1.')
    .trim();
}

function compileLaws() {
  const dart = join(root, 'dart');
  if (!existsSync(join(dart, '.dart_tool/package_config.json'))) {
    execFileSync(flutterBinary, ['pub', 'get'], { cwd: dart, stdio: 'inherit' });
  }
  const webSdk = join(sdk, 'bin/cache/flutter_web_sdk/kernel');
  if (!existsSync(webSdk)) {
    execFileSync(flutterBinary, ['precache', '--web'], { stdio: 'inherit' });
  }
  const out = join(work, 'laws.js');
  execFileSync(
    join(sdk, 'bin/cache/dart-sdk/bin', `dart${executable}`),
    [
      'compile',
      'js',
      `--platform-binaries=${webSdk}`,
      '--invoker=flutter_tool',
      '-Ddart.vm.product=true',
      '-O4',
      '--no-source-maps',
      '--packages=.dart_tool/package_config.json',
      '-o',
      out,
      'bin/laws.dart',
    ],
    { cwd: dart, stdio: ['ignore', 'inherit', 'inherit'] },
  );
  return (
    `${readFileSync(out, 'utf8').replace(/\/\/# sourceMappingURL.*\n?/, '')}\n` +
    'export const plan = globalThis.liquidGlassPlan;\n' +
    'export const maxShapes = globalThis.liquidGlassMaxShapes;\n' +
    'delete globalThis.liquidGlassPlan;\n' +
    'delete globalThis.liquidGlassMaxShapes;\n'
  );
}

function scenes() {
  const pill = { x: 40, y: 60, width: 200, height: 52 };
  const round = { x: 60, y: 200, width: 120, height: 120, shape: 'oval' };
  const small = { x: 60, y: 200, width: 60, height: 38 };
  const panel = {
    x: 20, y: 300, width: 320, height: 240, shape: 'superellipse', radius: 34,
  };
  const cut = { ...pill, x: -30, y: -10 };
  const wide = { x: 4, y: 4, width: 382, height: 632, shape: 'superellipse', radius: 40 };
  const sheet = { ...panel, topRadius: 40, bottomRadius: 8 };
  const red = [1, 0.2, 0.2, 0.6];
  const fused = [pill, { ...pill, x: 246, width: 52 }];
  const settings = [
    ...['regular', 'clear', 'lens', 'switchThumb', 'sliderThumb', 'loupe'].map(
      (kind) => ({ kind }),
    ),
    { kind: 'custom' },
    { kind: 'custom', blur: 0 },
    { kind: 'custom', blur: 30 },
    { kind: 'custom', blur: 12, colorModel: { kind: 'direct', saturation: 1.4 } },
    {
      kind: 'custom',
      blur: 3,
      colorModel: { kind: 'direct' },
      lens: {
        pull: 8, pullDepth: 20, shrink: 0.1,
        aberration: 6, aberrationDepth: 12, dispersion: 0.4,
      },
    },
  ];
  const found = [];
  for (const setting of settings) {
    for (const theme of [
      { brightness: 'light' },
      { brightness: 'dark' },
      { brightness: 'light', reduceTransparency: true },
    ]) {
      for (const devicePixelRatio of [1, 2, 3]) {
        for (const shapes of [
          [pill], [round], [small], [panel], [sheet], [cut], [wide],
          [{ ...pill, tint: red }], fused,
          [fused[0], { ...fused[1], tint: red }],
          [fused[0], { ...fused[1], visibility: 0.5 }],
        ]) {
          found.push({
            settings: setting,
            theme,
            shapes,
            blend: shapes.length > 1 ? 20 : 0,
            view: { width: 390, height: 640, devicePixelRatio },
          });
        }
      }
    }
  }
  return found;
}

function check(plan, uniforms) {
  const used = new Set();
  const fits = (program, values, scene) => {
    const declared = uniforms[program];
    if (!declared) fail(`the laws draw with ${program}, which is not built`);
    used.add(program);
    for (const [name, length] of Object.entries(declared)) {
      if (length === 'sampler' || name === 'uGlows') continue;
      if (values[name]?.length !== length) {
        fail(
          `${program} takes ${length} floats of ${name}, the laws give ` +
            `${values[name]?.length ?? 'none'} for ${JSON.stringify(scene)}`,
        );
      }
      if (values[name].some((value) => !Number.isFinite(value))) {
        fail(`${name} is not finite for ${JSON.stringify(scene)}`);
      }
    }
    for (const name of Object.keys(values)) {
      if (!(name in declared)) fail(`${program} takes no ${name}`);
    }
  };
  let count = 0;
  for (const scene of scenes()) {
    const drawn = plan(JSON.stringify(scene));
    if (!drawn) fail(`nothing drawn for ${JSON.stringify(scene)}`);
    fits(drawn.program, drawn.uniforms, scene);
    for (const pass of drawn.copy.passes) fits(pass.program, pass.uniforms, scene);
    count++;
  }
  return { count, used };
}

rmSync(work, { recursive: true, force: true });
mkdirSync(work, { recursive: true });
mkdirSync(made, { recursive: true });
mkdirSync(dist, { recursive: true });

const compiled = (names) =>
  names.map((name) => impellerc(join(library, `${name}.frag`), 'runtime'));
const tiles = (name) => impellerc(join(library, 'gpu', `${name}.glsl`), 'gpu');
const core = Object.fromEntries([
  ...compiled([...finals, ...levels]),
  tiles('tile_shapes_fragment'),
  impellerc(join(root, 'shaders/shape_mask.frag'), 'runtime'),
  impellerc(join(root, 'shaders/shape_shadow.frag'), 'runtime'),
]);
const seldom = Object.fromEntries([
  ...compiled(rare),
  tiles('tile_shapes_tint_fragment'),
  tiles('tile_shapes_looks_fragment'),
]);

const written = {
  'laws.js': compileLaws(),
  'shaders.js': moduleOf(core),
  'shaders-rare.js': moduleOf(seldom),
};
function moduleOf(shaders) {
  const entries = Object.entries(shaders).map(
    ([name, text]) => `${JSON.stringify(name)}:${JSON.stringify(squeezed(text))}`,
  );
  return `export const shaders={${entries.join(',\n')}};\n`;
}
for (const [name, text] of Object.entries(written)) {
  writeFileSync(join(made, name), text);
}
for (const name of ['liquid-glass.js', 'liquid-glass.d.ts']) {
  copyFileSync(join(root, 'src', name), join(made, name));
}

const { plan } = await import(pathToFileURL(join(made, 'laws.js')).href);
const uniforms = Object.fromEntries(
  Object.entries({ ...core, ...seldom }).map(([name, text]) => [
    name,
    uniformsOf(text),
  ]),
);
const { count, used } = check(plan, uniforms);
console.log(`${count} scenes fit ${used.size} programs: ${[...used].join(', ')}`);

for (const name of [...Object.keys(written), 'liquid-glass.js']) {
  const bytes = readFileSync(join(made, name));
  console.log(
    `${name}: ${bytes.length} bytes, ${gzipSync(bytes, { level: 9 }).length} gzip`,
  );
}
for (const name of readdirSync(made)) renameSync(join(made, name), join(dist, name));
