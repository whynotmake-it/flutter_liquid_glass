import { matchName } from './match.mjs';

class ApiFilter extends HTMLElement {
  connectedCallback() {
    const form = this.querySelector('form')!;
    const input = form.querySelector('input')!;
    const [kind, library] = form.querySelectorAll('select') as unknown as [HTMLSelectElement, HTMLSelectElement];
    const packages = this.querySelector<HTMLElement>('[data-libraries]')!;
    const count = this.querySelector<HTMLElement>('.api-count')!;
    const sections = [...this.querySelectorAll<HTMLElement>('[data-group]')].map((section) => ({
      section,
      names: [...section.querySelectorAll('li')].map((item) => ({
        item,
        link: item.firstElementChild as HTMLAnchorElement,
        name: item.textContent!.trim(),
        libraries: item.dataset.l!.split(' '),
      })),
    }));
    let shown: HTMLAnchorElement[] = [];
    let best: HTMLAnchorElement | undefined;

    const apply = (write: boolean) => {
      const tokens = input.value.toLowerCase().split(/[\s.]+/).filter(Boolean);
      const index = library.selectedOptions[0]?.dataset.index;
      const filtered = tokens.length > 0 || kind.value !== '' || index !== undefined;
      shown = [];
      best = undefined;
      let top = -Infinity;
      for (const { section, names } of sections) {
        const inKind = kind.value === '' || section.dataset.group === kind.value;
        let any = false;
        for (const { item, link, name, libraries } of names) {
          const scores = inKind && (index === undefined || libraries.includes(index)) ? tokens.map((token) => matchName(token, name)?.score) : [undefined];
          const visible = scores.every((score) => score !== undefined);
          item.hidden = !visible;
          if (!visible) continue;
          any = true;
          shown.push(link);
          const score = (scores as number[]).reduce((sum, value) => sum + value, 0);
          if (score > top) {
            top = score;
            best = link;
          }
        }
        section.hidden = !any;
      }
      packages.hidden = filtered;
      count.textContent = filtered ? `${shown.length === 0 ? 'No name fits' : shown.length === 1 ? '1 name' : `${shown.length} names`}` : '';
      if (!write) return;
      const url = new URL(location.href);
      for (const field of [input, kind, library]) {
        if (field.value.trim()) url.searchParams.set(field.name, field.value.trim());
        else url.searchParams.delete(field.name);
      }
      history.replaceState(history.state, '', url);
    };

    const read = () => {
      const params = new URLSearchParams(location.search);
      input.value = params.get('q') ?? input.value;
      kind.value = params.get('kind') ?? '';
      library.value = params.get('library') ?? '';
      apply(false);
    };

    form.addEventListener('submit', (event) => {
      event.preventDefault();
      if (input.value.trim()) best?.click();
    });
    form.addEventListener('input', () => apply(true));
    this.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && event.target === input && input.value) {
        input.value = '';
        apply(true);
        return;
      }
      if (event.key !== 'ArrowDown' && event.key !== 'ArrowUp') return;
      const from = document.activeElement === input ? -1 : shown.indexOf(document.activeElement as HTMLAnchorElement);
      if (from < 0 && (document.activeElement !== input || event.key === 'ArrowUp')) return;
      event.preventDefault();
      const next = from + (event.key === 'ArrowDown' ? 1 : -1);
      if (next < 0) input.focus();
      else shown[Math.min(next, shown.length - 1)]?.focus();
    });
    read();
  }
}
customElements.define('api-filter', ApiFilter);
