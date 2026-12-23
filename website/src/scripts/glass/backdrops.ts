import alpine from '../../../../packages/apple_liquid_glass/example/assets/backdrops/alpine.webp?url';
import aurora from '../../../../packages/apple_liquid_glass/example/assets/backdrops/aurora.webp?url';
import bloom from '../../../../packages/apple_liquid_glass/example/assets/backdrops/bloom.webp?url';
import city from '../../../../packages/apple_liquid_glass/example/assets/backdrops/city.webp?url';
import coast from '../../../../packages/apple_liquid_glass/example/assets/backdrops/coast.webp?url';
import dunes from '../../../../packages/apple_liquid_glass/example/assets/backdrops/dunes.webp?url';

export const photos = { bloom, aurora, coast, city, alpine, dunes };
export type Photo = keyof typeof photos;
export type Drawn = 'grid' | 'type';
export type Backdrop = Photo | Drawn;
export const drawn: readonly Drawn[] = ['grid', 'type'];
export const isPhoto = (backdrop: string): backdrop is Photo => Object.hasOwn(photos, backdrop);

const loading = new Map<Photo, Promise<HTMLImageElement>>();

export function photo(of: Photo): Promise<HTMLImageElement> {
  const known = loading.get(of);
  if (known) return known;
  const image = new Image();
  image.src = photos[of];
  const loaded = image.decode().then(() => image);
  loading.set(of, loaded);
  return loaded;
}

const words = ['Light bends where', 'glass comes to an', 'edge. Drag it over', 'a word and read.'];

/** Paints a drawn backdrop in the site's own colors. */
export async function draw(of: Drawn, canvas: HTMLCanvasElement, width: number, height: number, ratio: number) {
  canvas.width = Math.round(width * ratio);
  canvas.height = Math.round(height * ratio);
  const paint = canvas.getContext('2d')!;
  const style = getComputedStyle(document.documentElement);
  const color = (token: string) => style.getPropertyValue(token).trim();
  paint.scale(ratio, ratio);
  paint.fillStyle = color('--pane-2');
  paint.fillRect(0, 0, width, height);
  if (of === 'type') return drawType(paint, width, height, color);
  drawGrid(paint, width, height, color);
}

async function drawType(paint: CanvasRenderingContext2D, width: number, height: number, color: (token: string) => string) {
  const inset = Math.max(14, width * 0.03);
  const fontOf = (size: number) => `620 ${size}px Archivo`;
  await document.fonts.load(fontOf(100), 'Light');
  paint.letterSpacing = '-0.03em';
  paint.font = fontOf(100);
  const widest = Math.max(...words.map((line) => paint.measureText(line).width));
  const size = ((width - inset * 2) / widest) * 100;
  const pitch = size * 1.02;
  const count = Math.max(1, Math.round(height / pitch));
  const top = (height - pitch * count) / 2 + size * 0.86;
  paint.font = fontOf(size);
  for (let index = -1; index <= count; index += 1) {
    const line = words[(index + words.length) % words.length]!;
    paint.fillStyle = color(index % 4 === 1 ? '--edge' : '--ink');
    paint.fillText(line, inset, top + index * pitch);
  }
}

function drawGrid(paint: CanvasRenderingContext2D, width: number, height: number, color: (token: string) => string) {
  const pitch = 24;
  const [middleX, middleY] = [Math.round(width / 2), Math.round(height / 2)];
  const lines = (every: number, stroke: string, thickness: number) => {
    paint.strokeStyle = stroke;
    paint.lineWidth = thickness;
    paint.beginPath();
    const step = pitch * every;
    for (let x = middleX % step; x <= width; x += step) {
      paint.moveTo(x, 0);
      paint.lineTo(x, height);
    }
    for (let y = middleY % step; y <= height; y += step) {
      paint.moveTo(0, y);
      paint.lineTo(width, y);
    }
    paint.stroke();
  };
  lines(1, color('--line-strong'), 1);
  lines(4, color('--ink-2'), 1.5);
  const spots = ['--red', '--amber', '--edge', '--blue'];
  for (let x = middleX % (pitch * 4) - pitch * 2, column = 0; x < width + pitch; x += pitch * 4, column += 1) {
    for (let y = middleY % (pitch * 4) - pitch * 2, row = 0; y < height + pitch; y += pitch * 4, row += 1) {
      paint.fillStyle = color(spots[(column + row * 3) % spots.length]!);
      paint.beginPath();
      paint.arc(x, y, pitch * 0.42, 0, Math.PI * 2);
      paint.fill();
    }
  }
}
