// npm run check:lab [-- --states 50] [--seed 7] [--keep]
//
// The lab and <Tune> write Dart in the browser. This writes the code of every preset and of random
// states of the lab, then holds it to the package: `dart format` changes nothing, `dart analyze`
// finds nothing, every file builds, and its settings, theme and outlines are equal to what the
// stage drew them from.
import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { layOut, textOf } from '../src/lib/glass/code.ts';
import { settingsCode, shapeCode, themeCode, variedCode } from '../src/lib/glass/dart.ts';
import { decodeLab, encodeLab, labCode, labOf } from '../src/lib/glass/lab.ts';
import { colorModels, kinds, parameters, shapeNames, valueOf, withValue } from '../src/lib/glass/parameters.ts';
import { presets } from '../src/lib/glass/presets.ts';

const flag = (name, fallback) => {
  const at = process.argv.indexOf(`--${name}`);
  return at < 0 ? fallback : Number(process.argv[at + 1]);
};
const root = fileURLToPath(new URL('../glass-webgl/dart/', import.meta.url));
const out = join(root, 'lab_check');
const bin = process.env.FLUTTER_ROOT ? `${process.env.FLUTTER_ROOT}/bin/` : '';

let seed = flag('seed', 7);
const chance = () => {
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const among = (from, to, step = 1) => Number((from + Math.round((chance() * (to - from)) / step) * step).toFixed(4));
const one = (options) => options[Math.floor(chance() * options.length)];
const color = () => [0, 0, 0, 0].map(() => among(0, 255).toString(16).padStart(2, '0')).join('');
const labels = ['Done', "Don't stop", 'Cost: $5', 'back\\slash', 'A label that is long enough to wrap it', undefined, undefined];

const fields = (owner, under) =>
  Object.fromEntries(
    parameters
      .filter((entry) => entry.owner === owner && entry.path.length === under.length + 1 && under.every((part, at) => entry.path[at] === part))
      .filter((entry) => ('from' in entry || 'toggle' in entry) && chance() < 0.6)
      .map((entry) => [entry.name, 'from' in entry ? among(entry.from, entry.to, entry.step) : chance() < 0.5]),
  );

const randomState = () =>
  labOf({
    theme: { brightness: one(['light', 'dark', undefined]), ...fields('theme', []) },
    layers: Array.from({ length: among(1, 3) }, () => ({
      settings: {
        ...fields('settings', []),
        kind: one([...Object.keys(kinds), 'custom', 'custom', 'custom']),
        colorModel: { ...fields('settings', ['colorModel']), kind: one([...Object.keys(colorModels), 'direct', 'direct']) },
        lens: chance() < 0.5 ? fields('settings', ['lens']) : undefined,
        shadows: Array.from({ length: among(0, 2) }, () => ({
          color: color(), x: among(-20, 20), y: among(-20, 20), blurRadius: among(0, 60), spreadRadius: among(-10, 10),
        })),
      },
      blend: among(0, 80),
      shapes: Array.from({ length: among(1, 4) }, () => ({
        ...fields('shapes', []),
        x: among(-300, 300),
        y: among(-200, 200),
        width: among(24, 360),
        height: among(24, 240),
        shape: one(Object.keys(shapeNames)),
        tint: chance() < 0.4 ? color() : undefined,
        label: one(labels),
      })),
    })),
  });

const states = [
  ...presets.map(({ title, lab }) => ({ title, lab })),
  ...Array.from({ length: flag('states', 50) }, (_, index) => ({ title: `random ${index}`, lab: randomState() })),
  { title: 'empty', lab: labOf({}) },
];

for (const { title, lab } of states) {
  const back = await decodeLab(await encodeLab(lab));
  if (JSON.stringify(back) !== JSON.stringify(lab)) throw new Error(`${title} comes back from its link changed`);
}

rmSync(out, { recursive: true, force: true });
mkdirSync(join(out, 'states'), { recursive: true });
writeFileSync(
  join(out, 'states', 'analysis_options.yaml'),
  `analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
linter:
  rules:
    - prefer_const_constructors
    - prefer_const_literals_to_create_immutables
    - prefer_single_quotes
    - unnecessary_const
    - unnecessary_string_escapes
    - use_key_in_widget_constructors
`,
);

const nameOf = (index) => `Glass${String(index).padStart(2, '0')}`;
states.forEach(({ lab }, index) => {
  const brightness = lab.theme.brightness ?? (index % 2 ? 'dark' : 'light');
  const code = textOf(labCode(lab, { brightness }, nameOf(index)));
  writeFileSync(join(out, 'states', `state_${String(index).padStart(2, '0')}.dart`), `${code}\n`);
});

const expression = (code) => textOf(layOut(code, { width: 1000 }));
const literal = (value) => `jsonDecode(r'''${JSON.stringify(value)}''') as Json`;
const equal = states.flatMap(({ title, lab }) => [
  `    // ${title}`,
  `    expect(${expression(themeCode({ brightness: 'light', highContrast: false, reduceMotion: false, ...lab.theme }, new Set(['theme.highContrast', 'theme.reduceMotion'])))}, themeOf(${literal(lab.theme)}));`,
  ...lab.layers.flatMap((layer) => [
    `    expect(${expression(settingsCode(layer.settings))}, settingsOf(${literal(layer.settings)}));`,
    ...layer.shapes.map((shape) => `    expect(${expression(shapeCode(shape))}, RequestedShape.of(${literal(shape)}).outline);`),
  ]),
]);

const varied = parameters.map((parameter) => {
  const [head] = parameter.path;
  const settings = {
    castsShadow: { kind: 'regular' },
    lift: { kind: 'lens', lift: 0.5 },
    open: { kind: 'loupe', open: 0.5 },
    colorModel: { kind: 'custom', colorModel: { kind: 'direct' } },
  }[parameter.owner === 'settings' ? head : ''] ?? { kind: 'custom' };
  const shape = parameter.name === 'shape' ? 'capsule' : 'superellipse';
  let look = { settings, blend: 20, theme: {}, shapes: [{ x: 0, y: 0, width: 200, height: 90, shape, radius: 24, tint: [1, 0, 0, 1] }] };
  if (valueOf(look, parameter) === undefined) look = withValue(look, parameter, parameter.start);
  return expression(variedCode(look, [parameter])[0]);
});

writeFileSync(
  join(out, 'lab_test.dart'),
  `import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_webgl_laws/request.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

${states.map((_, index) => `import 'states/state_${String(index).padStart(2, '0')}.dart';`).join('\n')}

void main() {
  test('the code holds what the stage drew', () {
${equal.join('\n')}
  });

  test('every value a figure varies has a line', () {
    const child = SizedBox();
    expect([${varied.join(', ')}], hasLength(${varied.length}));
  });

  for (final (index, glass) in const <Widget>[${states.map((_, index) => `${nameOf(index)}()`).join(', ')}].indexed) {
    testWidgets('state $index builds', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: OverflowBox(maxWidth: 4000, maxHeight: 4000, child: Center(child: glass)),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
`,
);

const run = (command, args) => {
  try {
    return execFileSync(`${bin}${command}`, args, { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
  } catch (error) {
    console.error(`${command} ${args.join(' ')}\n${error.stdout}${error.stderr}`);
    process.exit(1);
  }
};
run('dart', ['format', '--output=show', '--set-exit-if-changed', '--summary=none', ...states.map((_, index) => `lab_check/states/state_${String(index).padStart(2, '0')}.dart`)]);
run('dart', ['analyze', '--fatal-infos', 'lab_check']);
run('flutter', ['test', 'lab_check/lab_test.dart']);
if (!process.argv.includes('--keep')) rmSync(out, { recursive: true, force: true });
console.log(`The code of ${states.length} states of the lab and ${varied.length} varied values is formatted, analyzed, built and equal to what the stage draws.`);
