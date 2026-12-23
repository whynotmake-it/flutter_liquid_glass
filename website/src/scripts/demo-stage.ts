type Theme = 'light' | 'dark';
type LiveView = { update(state: { theme: Theme }): void; dispose(): void };
type Embed = { mountDemo(element: HTMLElement, options: { id: string; theme: Theme }): Promise<LiveView> | LiveView };

const base = import.meta.env.BASE_URL.replace(/\/$/, '');
const still = matchMedia('(prefers-reduced-motion: reduce)');
const theme = (): Theme => (document.documentElement.dataset.theme === 'light' ? 'light' : 'dark');

let embed: Promise<Embed> | null = null;
const loadEmbed = () => (embed ??= import(/* @vite-ignore */ `${base}/live/embed.js`) as Promise<Embed>);

const stages = new Set<DemoStage>();
const seen = new IntersectionObserver(
  (entries) => {
    for (const entry of entries) (entry.target as DemoStage).visible = entry.isIntersecting;
  },
  { rootMargin: '120px' },
);
new MutationObserver(() => stages.forEach((stage) => stage.themeChanged())).observe(document.documentElement, {
  attributeFilter: ['data-theme'],
});

class DemoStage extends HTMLElement {
  #visible = false;
  #view: LiveView | null = null;
  #mode: 'glass' | 'live' = 'glass';
  #paused = false;

  connectedCallback() {
    stages.add(this);
    seen.observe(this);
    this.querySelectorAll<HTMLButtonElement>('[data-mode]').forEach((button) =>
      button.addEventListener('click', () => this.#show(button.dataset.mode as 'glass' | 'live')),
    );
    this.querySelector<HTMLButtonElement>('[data-pause]')?.addEventListener('click', () => this.#pause(!this.#paused));
  }

  disconnectedCallback() {
    stages.delete(this);
    seen.unobserve(this);
    this.#view?.dispose();
    this.#view = null;
  }

  set visible(value: boolean) {
    this.#visible = value;
    this.#play();
  }

  themeChanged() {
    this.#view?.update({ theme: theme() });
    this.#play();
  }

  #pause(value: boolean) {
    this.#paused = value;
    this.querySelector('[data-pause]')!.textContent = value ? 'Play' : 'Pause';
    this.#play();
  }

  #play() {
    for (const video of this.querySelectorAll('video')) {
      const current = video.classList.contains(`on-${theme()}`);
      if (!this.#visible || !current || this.#paused || this.#mode === 'live') {
        video.pause();
        continue;
      }
      if (!video.src) {
        video.src = video.dataset.src!;
        if (still.matches) video.controls = true;
      }
      if (!still.matches) video.play().catch(() => {});
    }
  }

  async #show(mode: 'glass' | 'live') {
    this.#mode = mode;
    for (const button of this.querySelectorAll<HTMLButtonElement>('[data-mode]')) {
      button.setAttribute('aria-pressed', String(button.dataset.mode === mode));
    }
    const live = this.querySelector<HTMLElement>('.live')!;
    live.hidden = mode !== 'live';
    this.querySelector<HTMLElement>('[data-pause]')?.toggleAttribute('hidden', mode === 'live');
    this.#play();
    const hint = this.querySelector<HTMLElement>('.hint')!;
    hint.hidden = mode !== 'live' || !this.#view;
    if (mode !== 'live' || this.#view) return;
    const button = this.querySelector<HTMLButtonElement>('[data-mode="live"]')!;
    const label = button.textContent;
    button.textContent = 'Loading';
    try {
      const { mountDemo } = await loadEmbed();
      this.#view = await mountDemo(live, { id: this.dataset.id!, theme: theme() });
      hint.hidden = this.#mode !== 'live';
    } catch (error) {
      console.error(error);
      this.#show('glass');
    } finally {
      button.textContent = label;
    }
  }
}
if (!customElements.get('demo-stage')) customElements.define('demo-stage', DemoStage);
