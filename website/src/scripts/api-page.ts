import './demo-stage';

document.addEventListener('click', async (event) => {
  const button = (event.target as Element).closest?.<HTMLButtonElement>('button[data-copy]');
  if (!button) return;
  await navigator.clipboard.writeText(button.dataset.copy!);
  button.textContent = 'Copied';
  setTimeout(() => (button.textContent = 'Copy'), 1600);
});

const openTarget = () => {
  const target = document.getElementById(decodeURIComponent(location.hash.slice(1)));
  const fold = target?.closest('details');
  if (!fold || fold.open) return;
  fold.open = true;
  target!.scrollIntoView();
};
addEventListener('hashchange', openTarget);
openTarget();
