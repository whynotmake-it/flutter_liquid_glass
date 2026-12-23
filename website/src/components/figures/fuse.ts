import { contour, fuse, slab } from './field.ts';

export const start = { gap: -72 };
export const ways = [
  { byAngle: false, name: 'The same blend everywhere', color: '--red' },
  { byAngle: true, name: 'Blend by the angle', color: '--edge' },
];

const body = (gap: number, byAngle: boolean) => {
  const shapes = [slab(90 - gap / 2, 60, 116, 64, 32), slab(210 + gap / 2, 60, 116, 64, 32)];
  return contour(fuse(shapes, 24, byAngle), 300, 120, 2);
};

export const draw = ({ gap }: typeof start) =>
  ways
    .map(
      ({ byAngle, name, color }, index) => `
    <svg x="${index * 324}" y="0" width="300" height="146" viewBox="0 0 300 146">
      <text class="strong" x="0" y="16">${name}</text>
      <g transform="translate(0 24)">
        <path d="${body(gap - 4, byAngle)}" fill="var(--pane)" stroke="var(${color})" stroke-width="2.5" />
        <path d="M0 28H300M0 92H300" stroke="var(--ink)" stroke-opacity="0.55" stroke-dasharray="3 5" />
      </g>
    </svg>`,
    )
    .join('');
