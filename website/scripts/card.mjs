// npm run card: the picture of the site that links to it show, taken from its hero.
import { chromium } from 'playwright-core';

const [base = 'http://localhost:4401'] = process.argv.slice(2);
const browser = await chromium.launch({ channel: process.env.CHROME_CHANNEL ?? 'chrome-beta', headless: true, args: ['--use-angle=metal'] });
const page = await browser.newPage({ viewport: { width: 1200, height: 630 }, colorScheme: 'light' });
await page.goto(new URL('/', base).href, { waitUntil: 'load', timeout: 120_000 });
await page.locator('glass-hero.glazed').waitFor();
await page.addStyleTag({
  content: `header.header, .under, section { display: none !important; }
    :root { --sl-nav-height: 0rem !important; }
    .hero { position: fixed !important; z-index: 9; inset: 0; background: var(--ground); padding-top: 9.2rem !important; }
    .hint { display: none; }`,
});
await page.waitForTimeout(4000);
await page.screenshot({ path: 'public/card.jpg', type: 'jpeg', quality: 88 });
await browser.close();
