// Mounts live demos in a page of the site:
//
//   const { mountDemo } = await import('/live/embed.js');
//   const view = await mountDemo(element, { id: 'switch/basic', theme: 'dark' });
//   view.update({ theme: 'light' });
//   view.dispose();
//
// The element has the size of the demo. One Flutter engine, loaded when the
// first demo is mounted, draws every demo of the page.
//
// Options: id, theme ('light' | 'dark'), renderer ('fake' | 'liquid' |
// 'flat'), pageColor ('#rrggbb'), reduceTransparency, highContrast,
// reduceMotion, showBorders (booleans), glassSlider (0 to 1) and onReady,
// called once the demo is on screen.

const base = new URL('.', import.meta.url).href;

/// Everything about how the engine loads and draws. Real glass on the web
/// waits for `enableWimp`: build_web.dart copies wimp with --wimp.
const loader = {
  entrypointBaseUrl: base,
  assetBase: base,
  canvasKitBaseUrl: `${base}canvaskit/`,
  canvasKitVariant: 'full',
  fontFallbackBaseUrl: `${base}fonts/`,
  suppressMultithreadingWarning: true,
};
const defaultRenderer = 'fake';

let engine;

/// Loads the engine ahead of the first demo, such as when a reader reaches
/// for the button that starts it.
export function preload() {
  engine ??= start().catch((error) => {
    engine = undefined;
    throw error;
  });
  return engine;
}

async function start() {
  await loadScript(`${base}flutter_bootstrap.js`);
  return new Promise((resolve, reject) => {
    globalThis._flutter.loader
      .load({
        config: loader,
        onEntrypointLoaded: async (initializer) => {
          try {
            const runner = await initializer.initializeEngine({
              ...loader,
              multiViewEnabled: true,
            });
            resolve(await runner.runApp());
          } catch (error) {
            reject(error);
          }
        },
      })
      .catch(reject);
  });
}

function loadScript(src) {
  return new Promise((resolve, reject) => {
    const script = document.createElement('script');
    script.src = src;
    script.onload = resolve;
    script.onerror = () => reject(new Error(`Could not load ${src}`));
    document.head.append(script);
  });
}

export async function mountDemo(element, options) {
  const app = await preload();
  const current = { renderer: defaultRenderer, ...defined(options) };
  const viewId = app.addView({ hostElement: element, initialData: current });
  let isMounted = true;
  return {
    update(changes) {
      if (!isMounted) return;
      Object.assign(current, defined(changes));
      globalThis.glassDocs?.set(viewId, current);
    },
    dispose() {
      if (!isMounted) return;
      isMounted = false;
      app.removeView(viewId);
    },
  };
}

function defined(options) {
  return Object.fromEntries(
    Object.entries(options ?? {}).filter(([, value]) => value !== undefined),
  );
}
