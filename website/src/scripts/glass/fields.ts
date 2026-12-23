import type { Color } from '../../../glass-webgl/src/liquid-glass.js';
import type { Parameter } from '../../lib/glass/parameters.ts';

type Field = { key: string; label?: string; hint?: string };
export type Limits = { from: number; to: number; step: number; unit?: string };

const safe = (text: string) => text.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');
const open = ({ key, hint }: Field) => `<div class="field" data-key="${safe(key)}"${hint ? ` title="${safe(hint)}"` : ''}>`;

const channel = (part: number) => Math.round(part * 255).toString(16).padStart(2, '0');

export const shownIn = (limits: Limits, value: number) => (limits.unit ? `${value} ${limits.unit}` : String(value));

export function rangeField(field: Field & Limits, value: number): string {
  const share = ((Math.min(field.to, Math.max(field.from, value)) - field.from) / (field.to - field.from)) * 100;
  return `${open(field)}<label class="named"><span>${safe(field.label ?? field.key)}</span><output>${shownIn(field, value)}</output>
    <input type="range" min="${field.from}" max="${field.to}" step="${field.step}" value="${value}" style="--at:${share}%" /></label></div>`;
}

export const toggleField = (field: Field, value: boolean) =>
  `${open(field)}<label class="toggle"><input type="checkbox"${value ? ' checked' : ''} /><span>${safe(field.label ?? field.key)}</span></label></div>`;

export const selectField = (field: Field, options: [value: string, label: string][], value: string) =>
  `${open(field)}<label class="named"><span>${safe(field.label ?? field.key)}</span><select>${options
    .map(([key, label]) => `<option value="${key}"${key === value ? ' selected' : ''}>${safe(label)}</option>`)
    .join('')}</select></label></div>`;

export const choiceField = (field: Field, options: [value: string, label: string][], value: string) =>
  `${open(field)}<fieldset class="choice"><legend>${safe(field.label ?? field.key)}</legend><div>${options
    .map(([key, label]) => `<label><input type="radio" name="lab-${field.key}" value="${key}"${key === value ? ' checked' : ''} /><span>${safe(label)}</span></label>`)
    .join('')}</div></fieldset></div>`;

export const textField = (field: Field, value: string) =>
  `${open(field)}<label class="named"><span>${safe(field.label ?? field.key)}</span><input type="text" maxlength="40" spellcheck="false" value="${safe(value)}" /></label></div>`;

export const colorField = (field: Field, [r, g, b, a]: Color) =>
  `${open(field)}<div class="tint"><label><span>${safe(field.label ?? field.key)}</span><input type="color" value="#${[r, g, b].map(channel).join('')}" /></label>
    <input type="range" min="0" max="1" step="0.01" value="${a.toFixed(2)}" style="--at:${a * 100}%" aria-label="Alpha of ${safe(field.label ?? field.key)}" /></div></div>`;

export function colorOfField(field: HTMLElement): Color {
  const [color, alpha] = field.querySelectorAll('input');
  const at = (index: number) => parseInt(color!.value.slice(1 + index * 2, 3 + index * 2), 16) / 255;
  return [at(0), at(1), at(2), Math.round(Number(alpha!.value) * 255) / 255];
}

export function parameterField(parameter: Parameter, key: string, value: unknown, hint?: string): string {
  const field = { key, label: parameter.name, hint };
  if ('toggle' in parameter) return toggleField(field, (value as boolean | undefined) ?? parameter.start);
  if ('from' in parameter) return rangeField({ ...field, ...parameter }, (value as number | undefined) ?? parameter.start);
  throw new Error(`${key} has a field of its own`);
}

export function fillRange(input: HTMLInputElement) {
  const [from, to] = [Number(input.min), Number(input.max)];
  input.style.setProperty('--at', `${((Number(input.value) - from) / (to - from)) * 100}%`);
}
