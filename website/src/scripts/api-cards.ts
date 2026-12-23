type Card = { name: string; kind: string; signature: string; summary: string; library: string };

const held = new Map<string, Promise<Record<string, Card> | null>>();
let card: HTMLElement | null = null;
let timer = 0;
let shownFor: Element | null = null;

const load = (page: string) => {
  let request = held.get(page);
  if (!request) {
    request = fetch(page.replace(/\/$/, '.json'))
      .then((response) => (response.ok ? response.json() : null))
      .catch(() => null);
    held.set(page, request);
  }
  return request;
};

const hide = () => {
  clearTimeout(timer);
  shownFor = null;
  if (card) card.hidden = true;
};

const show = async (link: HTMLAnchorElement) => {
  const [, member] = link.dataset.api!.split('#');
  const cards = await load(link.pathname);
  const data = cards?.[member ?? ''];
  if (!data || shownFor !== link) return;
  card ??= document.body.appendChild(Object.assign(document.createElement('div'), { className: 'api-card' }));
  card.replaceChildren();
  const signature = document.createElement('code');
  signature.textContent = data.signature;
  card.append(signature);
  if (data.summary) card.append(Object.assign(document.createElement('p'), { textContent: data.summary }));
  card.hidden = false;
  const at = link.getBoundingClientRect();
  const size = card.getBoundingClientRect();
  const left = Math.min(Math.max(12, at.left), innerWidth - size.width - 12);
  const above = at.top - size.height - 8;
  card.style.left = `${left}px`;
  card.style.top = `${above > 70 ? above : at.bottom + 8}px`;
};

if (matchMedia('(hover: hover)').matches) {
  document.addEventListener('pointerover', (event) => {
    const link = (event.target as Element).closest?.<HTMLAnchorElement>('a[data-api]');
    if (link === shownFor) return;
    hide();
    if (!link) return;
    shownFor = link;
    timer = window.setTimeout(() => show(link), 160);
  });
  document.addEventListener('scroll', hide, { passive: true, capture: true });
  document.addEventListener('pointerdown', hide);
}
