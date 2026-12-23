// node scripts/shot.mjs <path> <out.png> [--theme light|dark] [--width 1440] [--height 900] [--full] [--base http://localhost:4400] [--wait 600] [--scale 1]
import { chromium } from 'playwright-core';

const args = process.argv.slice(2);
const flag = (name, fallback) => {
  const at = args.indexOf(`--${name}`);
  return at < 0 ? fallback : args[at + 1];
};
const [target, out] = args;
const browser = await chromium.launch({ channel: 'chrome-beta', headless: true, args: ['--use-angle=metal'] });
const page = await browser.newPage({
  viewport: { width: Number(flag('width', 1440)), height: Number(flag('height', 900)) },
  deviceScaleFactor: Number(flag('scale', 1)),
  colorScheme: flag('theme', 'light'),
});
page.on('pageerror', (error) => console.log(`page error: ${error.message}`));
page.on('console', (message) => {
  if (message.type() === 'error') console.log(`console: ${message.text()}`);
});
await page.goto(new URL(target, flag('base', 'http://localhost:4400')).href, { waitUntil: 'load' });
if (args.includes('--full')) {
  const lines = Math.ceil((await page.evaluate(() => document.body.scrollHeight)) / 700);
  for (let at = 0; at < lines; at++) {
    await page.mouse.wheel(0, 700);
    await page.waitForTimeout(120);
  }
  await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' }));
}
await page.waitForTimeout(Number(flag('wait', 600)));
await page.screenshot({ path: out, fullPage: args.includes('--full') });
await browser.close();
