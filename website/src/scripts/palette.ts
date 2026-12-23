import { matchPhrases, searchNames } from './match.mjs';

type Entry = { name: string; kind: string; package: string; summary: string; members: string[]; url: string };
type Page = { name: string; url: string; topic: string; summary: string; words: string[] };
type Item = {
  url: string;
  title: string;
  marks?: number[];
  owner?: string;
  ownerMarks?: number[];
  word?: string;
  about?: string;
  aboutHtml?: string;
  look: 'code' | 'page' | 'text';
};
type Hit = {
  url: string;
  excerpt: string;
  meta: Record<string, string>;
  sub_results: { title: string; url: string; excerpt: string }[];
};
type Pagefind = {
  options(options: object): Promise<void>;
  debouncedSearch(query: string, options: object, wait: number): Promise<{ results: { data(): Promise<Hit> }[] } | null>;
};

const base = import.meta.env.BASE_URL.replace(/\/$/, '');
const storageKey = 'liquid-glass-recent';

let names: Promise<{ entries: Entry[]; pages: Page[] }> | null = null;
const loadNames = () =>
  (names ??= fetch(`${base}/api/names.json`)
    .then((response) => response.json())
    .then((data) => ({
      entries: data.names.map(([name, kind, owner, summary, members, slug]: [string, number, number, string, string, string?]) => ({
        name,
        kind: data.kinds[kind],
        package: data.packages[owner],
        summary,
        members: members ? members.split(/ (?!==|[-+*/<>[~])/) : [],
        url: `${base}/api/${data.packages[owner]}/${slug ?? name}/`,
      })),
      pages: data.pages.map(([name, slug, topic, summary, words]: [string, string, string, string, string[]]) => ({
        name,
        topic,
        summary,
        words,
        url: `${base}/${slug}/`,
      })),
    }))
    .catch(() => {
      names = null;
      return { entries: [], pages: [] };
    }));

let pagefind: Promise<Pagefind | null> | null = null;
const loadPagefind = () =>
  (pagefind ??= import(/* @vite-ignore */ `${base}/pagefind/pagefind.js`)
    .then(async (module: Pagefind) => {
      await module.options({ baseUrl: `${base}/`, excerptLength: 22 });
      return module;
    })
    .catch(() => null));

const recent = (): Item[] => {
  try {
    return JSON.parse(localStorage.getItem(storageKey) ?? '[]');
  } catch {
    return [];
  }
};

const remember = (item: Item) => {
  const { url, title, owner, word, look } = item;
  const kept = [{ url, title, owner, word, look: look === 'text' ? 'page' : look }, ...recent().filter((entry) => entry.url !== url)];
  try {
    localStorage.setItem(storageKey, JSON.stringify(kept.slice(0, 6)));
  } catch {}
};

const marked = (text: string, places: number[] = []) => {
  const out = document.createDocumentFragment();
  const at = new Set(places);
  let from = 0;
  while (from < text.length) {
    let to = from + 1;
    while (to < text.length && at.has(to) === at.has(from)) to++;
    const run = text.slice(from, to);
    if (at.has(from)) out.append(Object.assign(document.createElement('mark'), { textContent: run }));
    else out.append(run);
    from = to;
  }
  return out;
};

class Palette extends HTMLElement {
  #dialog = this.querySelector('dialog')!;
  #input = this.querySelector('input')!;
  #results = this.querySelector<HTMLElement>('.palette-results')!;
  #empty = this.querySelector<HTMLElement>('.palette-empty')!;
  #status = this.querySelector<HTMLElement>('[role=status]')!;
  #items: Item[] = [];
  #rows: HTMLAnchorElement[] = [];
  #active = 0;
  #run = 0;

  connectedCallback() {
    const button = this.querySelector<HTMLButtonElement>('.palette-open')!;
    const mac = /Mac|iPhone|iPad/.test(navigator.platform);
    this.querySelector('[data-shortcut]')!.textContent = mac ? '\u2318K' : 'Ctrl K';
    button.addEventListener('click', () => this.#open());
    button.addEventListener('pointerenter', () => void loadNames(), { once: true });
    this.querySelector('.palette-close')!.addEventListener('click', () => this.#dialog.close());
    this.#dialog.addEventListener('click', (event) => {
      if (event.target === this.#dialog) this.#dialog.close();
    });
    this.#input.addEventListener('input', () => this.#search());
    this.#dialog.addEventListener('keydown', (event) => this.#onKey(event));
    this.#results.addEventListener('pointermove', (event) => {
      const row = (event.target as Element).closest<HTMLAnchorElement>('.palette-row');
      if (row) this.#select(this.#rows.indexOf(row), false);
    });
    this.#results.addEventListener('click', (event) => {
      const row = (event.target as Element).closest<HTMLAnchorElement>('.palette-row');
      if (!row) return;
      remember(this.#items[this.#rows.indexOf(row)]!);
      if (!event.metaKey && !event.ctrlKey && !event.shiftKey) this.#dialog.close();
    });
    addEventListener('keydown', (event) => {
      if (event.key.toLowerCase() === 'k' && (event.metaKey || event.ctrlKey) && !event.shiftKey && !event.altKey) {
        event.preventDefault();
        if (this.#dialog.open) this.#dialog.close();
        else this.#open();
        return;
      }
      const at = event.target as HTMLElement;
      const typing = at.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(at.tagName);
      if (event.key === '/' && !typing && !event.metaKey && !event.ctrlKey && !event.altKey) {
        event.preventDefault();
        this.#open();
      }
    });
  }

  #open() {
    if (this.#dialog.open) return;
    this.#dialog.showModal();
    this.#input.focus();
    this.#input.select();
    void loadPagefind();
    void this.#search();
  }

  #onKey(event: KeyboardEvent) {
    const step = { ArrowDown: 1, ArrowUp: -1, PageDown: 5, PageUp: -5 }[event.key];
    if (step && this.#rows.length > 0) {
      event.preventDefault();
      const count = this.#rows.length;
      const next =
        Math.abs(step) === 1
          ? (this.#active + step + count) % count
          : Math.min(count - 1, Math.max(0, this.#active + step));
      this.#select(next, true);
    } else if (event.key === 'Enter' && event.target === this.#input && !event.isComposing) {
      const row = this.#rows[this.#active];
      if (!row) return;
      event.preventDefault();
      if (event.metaKey || event.ctrlKey) {
        remember(this.#items[this.#active]!);
        open(row.href, '_blank');
      } else row.click();
    }
  }

  #select(index: number, scroll: boolean) {
    this.#rows[this.#active]?.setAttribute('aria-selected', 'false');
    this.#active = index;
    const row = this.#rows[index];
    if (!row) {
      this.#input.removeAttribute('aria-activedescendant');
      return;
    }
    row.setAttribute('aria-selected', 'true');
    this.#input.setAttribute('aria-activedescendant', row.id);
    if (scroll) row.scrollIntoView({ block: 'nearest' });
    if (scroll && index === 0) this.#results.scrollTop = 0;
  }

  async #search() {
    const run = ++this.#run;
    const query = this.#input.value.trim();
    if (!query) {
      const visited = recent();
      const starts: Item[] = JSON.parse(this.dataset.starts!).map((start: { title: string; url: string }) => ({ ...start, look: 'page' }));
      this.#show([
        { title: 'Recent', items: visited, clear: true },
        { title: 'Start here', items: starts },
      ]);
      this.#say('');
      return;
    }
    const { entries, pages } = await loadNames();
    if (run !== this.#run) return;
    const api: Item[] = searchNames(query, entries, 7).map(({ entry, member, at, memberAt }: any) => ({
      url: member ? `${entry.url}#${encodeURIComponent(member)}` : entry.url,
      title: member ?? entry.name,
      marks: member ? memberAt : at,
      owner: member ? entry.name : undefined,
      ownerMarks: member ? at : undefined,
      word: member ? undefined : entry.kind,
      about: member ? undefined : entry.summary,
      look: 'code',
    }));
    const pageItem = (page: Page, marks?: number[]): Item => ({
      url: page.url,
      title: page.name,
      marks,
      word: page.topic,
      about: page.summary,
      look: 'page',
    });
    const known = pages
      .map((page) => ({ page, score: matchPhrases(query, page.words) }))
      .filter(({ score }) => score > 0)
      .sort((a, b) => b.score - a.score);
    const titled: Item[] = searchNames(
      query,
      pages.map((page) => ({ ...page, kind: 'page', package: page.url, members: [] })),
      4,
    ).map(({ entry, at }: any) => pageItem(entry, at));
    const named = known.filter(({ score }) => score === 3).map(({ page }) => pageItem(page));
    const starts = (item: Item) => item.title.toLowerCase().startsWith(query.toLowerCase());
    const rank = (item: Item) => (named.some((page) => page.url === item.url) || starts(item) ? 0 : item.word === 'Gallery' ? 2 : 1);
    const titles = [...named, ...titled, ...known.map(({ page }) => pageItem(page))]
      .filter((item, index, all) => all.findIndex((other) => other.url === item.url) === index)
      .sort((a, b) => rank(a) - rank(b))
      .slice(0, 4);
    const pagesFirst = titles.length > 0 && rank(titles[0]!) === 0;
    const groups = [
      { title: 'API', items: pagesFirst || titles.length === 0 ? api : api.slice(0, 4) },
      { title: 'Pages', items: titles },
    ];
    if (pagesFirst) groups.reverse();
    this.#show(groups);
    const found = await (await loadPagefind())?.debouncedSearch(query, {}, 90);
    if (run !== this.#run) return;
    const hits = await Promise.all((found?.results ?? []).slice(0, 7).map((result) => result.data()));
    if (run !== this.#run) return;
    const text = hits
      .map((hit): Item => {
        const [best] = hit.sub_results;
        const inside = best && best.url !== hit.url && best.title !== hit.meta.title;
        return {
          url: inside ? best.url : hit.url,
          title: inside ? best.title : (hit.meta.title ?? hit.url),
          word: inside ? hit.meta.title : pages.find((page) => page.url === hit.url)?.topic,
          aboutHtml: inside ? best.excerpt : hit.excerpt,
          look: 'text',
        };
      })
      .filter((hit) => !titles.some((title) => title.url === hit.url));
    this.#show(
      [...groups, { title: 'In the text', items: text }],
      this.#items[this.#active]?.url,
    );
    const count = this.#items.length;
    this.#empty.hidden = count > 0;
    this.#empty.textContent = `Nothing has "${query}" in its name or text.`;
    this.#say(count === 0 ? 'No results' : `${count} ${count === 1 ? 'result' : 'results'}`);
  }

  #say(text: string) {
    this.#status.textContent = text;
  }

  #show(groups: { title: string; items: Item[]; clear?: boolean }[], keep?: string) {
    this.#items = [];
    this.#rows = [];
    this.#empty.hidden = true;
    const out = document.createDocumentFragment();
    for (const { title, items, clear } of groups) {
      if (items.length === 0) continue;
      const group = document.createElement('div');
      group.className = 'palette-group';
      group.role = 'group';
      const heading = Object.assign(document.createElement('div'), { className: 'palette-title' });
      heading.append(Object.assign(document.createElement('span'), { textContent: title, id: `palette-${title.replaceAll(' ', '-')}` }));
      group.setAttribute('aria-labelledby', `palette-${title.replaceAll(' ', '-')}`);
      if (clear) {
        const button = Object.assign(document.createElement('button'), { type: 'button', className: 'palette-clear', textContent: 'Clear' });
        button.addEventListener('click', () => {
          localStorage.removeItem(storageKey);
          this.#input.focus();
          void this.#search();
        });
        heading.append(button);
      }
      group.append(heading, ...items.map((item) => this.#row(item)));
      out.append(group);
    }
    this.#results.replaceChildren(out);
    const at = keep ? this.#items.findIndex((item) => item.url === keep) : 0;
    this.#active = 0;
    if (!keep) this.#results.scrollTop = 0;
    this.#select(Math.max(0, at), false);
  }

  #row(item: Item) {
    const row = document.createElement('a');
    row.className = `palette-row is-${item.look}`;
    row.href = item.url;
    row.id = `palette-row-${this.#rows.length}`;
    row.role = 'option';
    row.tabIndex = -1;
    row.setAttribute('aria-selected', 'false');
    const name = Object.assign(document.createElement('span'), { className: 'palette-name' });
    if (item.owner) {
      const owner = Object.assign(document.createElement('span'), { className: 'palette-owner' });
      owner.append(marked(item.owner, item.ownerMarks), '.');
      name.append(owner);
    }
    name.append(marked(item.title, item.marks));
    const word = Object.assign(document.createElement('span'), { className: 'palette-word', textContent: item.word ?? '' });
    row.append(name, word);
    if (item.about || item.aboutHtml) {
      const about = Object.assign(document.createElement('span'), { className: 'palette-about' });
      if (item.aboutHtml) about.innerHTML = item.aboutHtml;
      else about.textContent = item.about!;
      row.append(about);
    }
    this.#items.push(item);
    this.#rows.push(row);
    return row;
  }
}
customElements.define('site-palette', Palette);
