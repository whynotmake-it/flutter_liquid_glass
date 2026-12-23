import { labOf } from './lab.ts';
import type { Lab } from './lab.ts';

const preset = (title: string, lab: unknown): { title: string; lab: Lab } => ({ title, lab: labOf(lab) });

export const presets = [
  preset('Clear lens', {
    backdrop: 'type',
    theme: {},
    layers: [
      {
        settings: {
          kind: 'custom',
          colorModel: { kind: 'lens' },
          refractionHeight: 46,
          refractionAmount: 74,
          blur: 0,
          lens: { pull: 14, pullDepth: 60, aberration: 9, aberrationDepth: 56 },
          shadows: [{ color: '00000038', y: 18, blurRadius: 40, spreadRadius: -6 }],
        },
        shapes: [{ x: -150, y: -150, width: 300, height: 300, shape: 'oval' }],
      },
    ],
  }),
  preset('iOS bars', {
    backdrop: 'alpine',
    theme: { brightness: 'light' },
    layers: [
      {
        settings: { kind: 'regular' },
        blend: 8,
        shapes: [
          { x: -290, y: -126, width: 92, height: 48, label: 'Edit' },
          { x: 134, y: -126, width: 48, height: 48, label: '+' },
          { x: 192, y: -126, width: 98, height: 48, label: 'Done', tint: '0a84ffff' },
        ],
      },
      {
        settings: { kind: 'regular' },
        blend: 14,
        shapes: [
          { x: -290, y: 54, width: 496, height: 72, label: 'Trails     Huts     Weather' },
          { x: 218, y: 54, width: 72, height: 72, label: 'All' },
        ],
      },
    ],
  }),
  preset('Smoked glass', {
    backdrop: 'city',
    theme: { brightness: 'dark' },
    layers: [
      {
        settings: {
          kind: 'custom',
          colorModel: { kind: 'direct', saturation: 1.5, transmissionGamma: 1.5, glintStrength: 0.9, contourStrength: 0.5 },
          refractionHeight: 26,
          refractionAmount: 60,
          blur: 7,
          shadows: [{ color: '00000080', y: 16, blurRadius: 48 }],
        },
        blend: 20,
        shapes: [{ x: -170, y: -150, width: 340, height: 210, shape: 'superellipse', radius: 40, tint: '10131a8c', label: 'Night drive' }],
      },
      {
        settings: { kind: 'clear' },
        blend: 14,
        shapes: [
          { x: -152, y: 86, width: 64, height: 64, shape: 'oval' },
          { x: -76, y: 86, width: 228, height: 64, label: 'Hold to talk' },
        ],
      },
    ],
  }),
  preset('Droplets', {
    backdrop: 'grid',
    theme: {},
    layers: [
      {
        settings: {
          kind: 'custom',
          colorModel: { kind: 'direct', saturation: 1.15, glintStrength: 1.6, contourStrength: 0.4, bevelShadowStrength: 0.16 },
          refractionHeight: 48,
          refractionAmount: 100,
          blur: 0,
          shadows: [{ color: '00000059', y: 10, blurRadius: 22 }],
        },
        blend: 44,
        shapes: [
          { x: -250, y: -140, width: 210, height: 210, shape: 'oval' },
          { x: -60, y: -10, width: 136, height: 136, shape: 'oval' },
          { x: 116, y: -120, width: 104, height: 104, shape: 'oval' },
          { x: 96, y: 74, width: 70, height: 70, shape: 'oval' },
          { x: 214, y: 40, width: 46, height: 46, shape: 'oval' },
          { x: -120, y: 118, width: 52, height: 52, shape: 'oval' },
        ],
      },
    ],
  }),
  preset('Thick prism', {
    backdrop: 'aurora',
    theme: { brightness: 'dark' },
    layers: [
      {
        settings: {
          kind: 'custom',
          colorModel: { kind: 'direct', saturation: 1.2, glintStrength: 1.6, contourStrength: 0.6, bevelShadowStrength: 0.12 },
          refractionHeight: 60,
          refractionAmount: 120,
          blur: 0,
          lens: { dispersion: -0.6 },
          shadows: [{ color: '00000066', y: 22, blurRadius: 44, spreadRadius: -8 }],
        },
        shapes: [{ x: -230, y: -150, width: 460, height: 230, shape: 'rectangle', radius: 36 }],
      },
    ],
  }),
  preset('Panel', {
    backdrop: 'coast',
    theme: { brightness: 'light' },
    layers: [
      {
        settings: { kind: 'regular' },
        blend: 20,
        shapes: [{ x: -210, y: -150, width: 420, height: 190, shape: 'superellipse', radius: 40, label: 'Cape walk, 6.2 km' }],
      },
      {
        settings: { kind: 'regular' },
        blend: 26,
        shapes: [
          { x: -210, y: 70, width: 72, height: 72, shape: 'oval', label: '-' },
          { x: -120, y: 70, width: 240, height: 72, tint: '12805cf2', label: 'Start' },
          { x: 138, y: 70, width: 72, height: 72, shape: 'oval', label: '+' },
        ],
      },
    ],
  }),
];
