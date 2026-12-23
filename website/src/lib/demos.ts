import fs from 'node:fs';
import path from 'node:path';
import { getCollection } from 'astro:content';
import { readGenerated, samples } from './data.mjs';

export type Frame = 'stage' | 'phone' | 'window' | 'bare';
export type Theme = 'light' | 'dark';

export interface Media {
  width: number;
  height: number;
  seconds?: number;
  themes: Theme[];
  frame: Frame;
  video: boolean;
  digest: string;
}

export interface Sample {
  text: string;
  links: [number, number, string | null, string?][];
  startLine?: number;
}

export interface DemoSample {
  code: Sample;
  full: Sample;
  regions: Record<string, Sample>;
  file: string;
  uses: string[];
}

const strict = process.env.DOCS_STRICT === '1';

export function fail(page: string, message: string): null {
  const text = `${page}: ${message}`;
  if (strict) throw new Error(text);
  console.warn(`[docs] ${text}`);
  return null;
}

/** Recordings are built apart from the pages, so a build may do without them (DOCS_MEDIA=skip). */
export function missingMedia(page: string, id: string): null {
  if (process.env.DOCS_MEDIA === 'skip') return null;
  return fail(page, `demo "${id}" has no recording`);
}

export function mediaOf(id: string): Media | null {
  const file = path.join(process.cwd(), 'public/media', `${id}.json`);
  if (!fs.existsSync(file)) return null;
  return JSON.parse(fs.readFileSync(file, 'utf8')) as Media;
}

type Staged = { id: string; frame?: Frame; height?: number; width?: number; zoom?: number; narrowest?: number };

export function stagedDemo(id: string): Staged | null {
  const all = readGenerated('demos.json', []) as Staged[];
  return all.find((demo) => demo.id === id) ?? null;
}

export function sampleOf(id: string): DemoSample | null {
  const all = samples() as { demos: Record<string, DemoSample> };
  return all.demos[id] ?? null;
}

export function sourceOf(file: string, region?: string): Sample | null {
  const all = samples() as { sources: Record<string, Sample> };
  return all.sources[region ? `${file}#${region}` : file] ?? null;
}

const demoTag = /<Demo\s[^>]*?\bid="([^"]+)"/;

/** The first demo of a page. */
export const leadIn = (body?: string) => body?.match(demoTag)?.[1];

const everyDemo = new RegExp(demoTag, 'g');
const demosIn = (body = '') => [...body.matchAll(everyDemo)].map(([, id]) => id);

let pages: Promise<Map<string, string[]>> | undefined;
const readPages = async () => new Map((await getCollection('docs')).map((entry) => [entry.id.replace(/\/index$/, ''), demosIn(entry.body)]));

/** The first demo of the page at `slug` whose code names `symbol`. */
export const demoWith = async (slug: string, symbol: string) => (await (pages ??= readPages())).get(slug)?.find((id) => sampleOf(id)?.uses.includes(symbol));
