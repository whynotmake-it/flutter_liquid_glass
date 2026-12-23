import { execFileSync } from 'node:child_process';
import { createServer } from 'node:http';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const out = resolve(process.env.OUT ?? join(root, '.compare'));
const only = process.argv.slice(2).filter((name) => !name.startsWith('--'));
const skipFlutter = process.argv.includes('--web-only');
const accept = process.argv.includes('--accept');
const measuredAt = join(root, 'compare/measured.json');
const measured = JSON.parse(readFileSync(measuredAt, 'utf8'));
const { chromium } = createRequire(
  join(resolve(process.env.PLAYWRIGHT_ROOT ?? root), 'package.json'),
)('playwright-core');
const file = JSON.parse(readFileSync(join(root, 'compare/scenes.json'), 'utf8'));
if (only.length) {
  file.scenes = Object.fromEntries(only.map((name) => [name, file.scenes[name]]));
}
const pixels = file.size.map((side) => side * file.devicePixelRatio);
const backdrops = join(out, 'backdrops');
mkdirSync(backdrops, { recursive: true });
writeFileSync(join(out, 'scenes.json'), JSON.stringify(file));

const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png',
  '.json': 'application/json', '.webp': 'image/webp',
};
const server = createServer((request, response) => {
  const path = decodeURIComponent(new URL(request.url, 'http://x').pathname);
  const from = path.startsWith('/out/') ? join(out, path.slice(4)) : join(root, path);
  try {
    const body = readFileSync(from);
    response.writeHead(200, {
      'content-type': types[extname(from)] ?? 'application/octet-stream',
    });
    response.end(body);
  } catch {
    response.writeHead(404).end();
  }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const origin = `http://127.0.0.1:${server.address().port}`;
const browser = await chromium.launch({
  channel: process.env.CHROME_CHANNEL ?? 'chrome-beta',
  headless: true,
  args: ['--use-angle=metal'],
});

const pictures = join(root, '../../packages/apple_liquid_glass/example/assets/backdrops');
const wanted = new Set(Object.values(file.scenes).map((scene) => scene.backdrop));
for (const name of wanted) {
  const to = join(backdrops, `${name}.png`);
  if (name === 'text') {
    const page = await browser.newPage();
    const data = await page.evaluate(([width, height]) => {
      const canvas = document.createElement('canvas');
      canvas.width = width;
      canvas.height = height;
      const paint = canvas.getContext('2d');
      paint.fillStyle = '#fbfaf7';
      paint.fillRect(0, 0, width, height);
      paint.fillStyle = '#17181c';
      paint.font = '500 34px Helvetica';
      const line = 'Glass bends what lies under it, and the page never knows. ';
      for (let row = 0; row * 48 < height; row++) {
        paint.fillText(line.repeat(3).slice(row * 5), 24, 46 + row * 48);
      }
      paint.fillStyle = '#e4572e';
      paint.fillRect(0, height * 0.6, width, 12);
      return canvas.toDataURL('image/png');
    }, pixels);
    writeFileSync(to, Buffer.from(data.split(',')[1], 'base64'));
    await page.close();
  } else {
    execFileSync('ffmpeg', [
      '-y', '-loglevel', 'error', '-i', join(pictures, `${name}.webp`),
      '-vf',
      `scale=${pixels.join(':')}:force_original_aspect_ratio=increase:flags=lanczos,crop=${pixels.join(':')}`,
      '-pix_fmt', 'rgb24', to,
    ]);
  }
}

if (!skipFlutter) {
  const flutter = process.env.FLUTTER_ROOT
    ? join(process.env.FLUTTER_ROOT, 'bin/flutter')
    : 'flutter';
  execFileSync(flutter, [
    'test', '--enable-impeller', '--enable-flutter-gpu',
    `--dart-define=SCENES=${join(out, 'scenes.json')}`,
    `--dart-define=BACKDROPS=${backdrops}`,
    `--dart-define=OUT=${out}`,
    'test/reference_test.dart',
  ], { cwd: join(root, 'dart'), stdio: 'inherit' });
}

const page = await browser.newPage({
  viewport: { width: 1200, height: 900 }, deviceScaleFactor: 1,
});
page.on('console', (message) => console.log(`page: ${message.text()}`));
page.on('pageerror', (error) => console.log(`page: ${error.message}`));
for (const name of Object.keys(file.scenes)) {
  await page.goto(`${origin}/compare/page.html`);
  await page.waitForFunction(() => window.ready);
  const web = await page.evaluate(
    ([scenes, scene]) => window.draw(scenes, scene, '/out/backdrops'),
    [file, name],
  );
  writeFileSync(join(out, `${name}-web.png`), Buffer.from(web.split(',')[1], 'base64'));
  const result = await page.evaluate(async ({ name, panes, ratio }) => {
    const read = async (path) => {
      const image = await createImageBitmap(await (await fetch(path)).blob(), {
        colorSpaceConversion: 'none',
      });
      const canvas = new OffscreenCanvas(image.width, image.height);
      const paint = canvas.getContext('2d');
      paint.drawImage(image, 0, 0);
      return paint.getImageData(0, 0, image.width, image.height);
    };
    const [a, b] = await Promise.all([
      read(`/out/${name}-flutter.png`), read(`/out/${name}-web.png`),
    ]);
    if (a.width !== b.width || a.height !== b.height) {
      return { error: `${a.width}x${a.height} against ${b.width}x${b.height}` };
    }
    const measure = (left, top, right, bottom) => {
      let sum = 0;
      let count = 0;
      let max = 0;
      let at = null;
      const levels = new Uint32Array(256);
      for (let y = Math.max(0, top); y < Math.min(a.height, bottom); y++) {
        for (let x = Math.max(0, left); x < Math.min(a.width, right); x++) {
          const i = (y * a.width + x) * 4;
          let worst = 0;
          for (let c = 0; c < 3; c++) {
            const off = Math.abs(a.data[i + c] - b.data[i + c]);
            sum += off;
            worst = Math.max(worst, off);
          }
          count++;
          levels[worst]++;
          if (worst > max) [max, at] = [worst, [x, y]];
        }
      }
      let seen = 0;
      let p99 = 0;
      while (p99 < 255 && (seen += levels[p99]) < count * 0.99) p99++;
      return { mean: +(sum / count / 3).toFixed(3), p99, max, at };
    };
    const canvas = new OffscreenCanvas(a.width * 3, a.height);
    const paint = canvas.getContext('2d');
    const off = new ImageData(a.width, a.height);
    for (let i = 0; i < a.data.length; i += 4) {
      for (let c = 0; c < 3; c++) {
        off.data[i + c] = Math.min(255, Math.abs(a.data[i + c] - b.data[i + c]) * 8);
      }
      off.data[i + 3] = 255;
    }
    paint.putImageData(a, 0, 0);
    paint.putImageData(b, a.width, 0);
    paint.putImageData(off, a.width * 2, 0);
    const blob = await canvas.convertToBlob({ type: 'image/png' });
    const bytes = new Uint8Array(await blob.arrayBuffer());
    let text = '';
    for (let i = 0; i < bytes.length; i += 32768) {
      text += String.fromCharCode(...bytes.subarray(i, i + 32768));
    }
    return {
      picture: btoa(text),
      whole: measure(0, 0, a.width, a.height),
      panes: panes.map(({ settings, shapes }) => ({
        kind: settings.kind,
        ...measure(
          Math.floor(Math.min(...shapes.map((s) => s.x)) * ratio),
          Math.floor(Math.min(...shapes.map((s) => s.y)) * ratio),
          Math.ceil(Math.max(...shapes.map((s) => s.x + s.width)) * ratio),
          Math.ceil(Math.max(...shapes.map((s) => s.y + s.height)) * ratio),
        ),
      })),
    };
  }, { name, panes: file.scenes[name].panes, ratio: file.devicePixelRatio });
  if (result.error) {
    console.log(`${name}: ${result.error}`);
    process.exitCode = 1;
    continue;
  }
  const { picture, whole, panes } = result;
  writeFileSync(join(out, `${name}-compare.png`), Buffer.from(picture, 'base64'));
  console.log(`${name}: whole ${JSON.stringify(whole)}`);
  for (const pane of panes) console.log(`  ${JSON.stringify(pane)}`);
  const now = { whole: whole.mean, p99: whole.p99, panes: panes.map((pane) => pane.mean) };
  if (accept) {
    measured[name] = now;
    continue;
  }
  const before = measured[name];
  const over = (value, held) => value > held * 1.2 + 0.01;
  const drifts = [
    ...(before ? [] : ['it was never measured']),
    ...(before && over(now.whole, before.whole) ? [`the mean was ${before.whole}`] : []),
    ...(before && now.p99 > before.p99 + 1 ? [`p99 was ${before.p99}`] : []),
    ...now.panes.flatMap((mean, index) =>
      before && over(mean, before.panes[index] ?? 0) ? [`pane ${index} was ${before.panes[index]}`] : [],
    ),
  ];
  if (drifts.length) {
    console.log(`  DRIFTED: ${drifts.join(', ')}`);
    process.exitCode = 1;
  }
}
if (accept) writeFileSync(measuredAt, `${JSON.stringify(measured, null, 2)}\n`);
await browser.close();
server.close();
