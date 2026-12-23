class GlassHero extends HTMLElement {
  async connectedCallback() {
    const [{ LiquidGlassStage, isSupported }, { HeroGlass }] = await Promise.all([
      import('../../glass-webgl/dist/liquid-glass.js'),
      import('./hero'),
      document.fonts.load('100px "Archivo Hero"', 'Liquid'),
    ]);
    if (!isSupported()) return;
    new HeroGlass(this, this.querySelector('canvas')!, [...this.querySelectorAll<HTMLElement>('.line')], [...this.querySelectorAll('img')], LiquidGlassStage);
  }
}
if (!customElements.get('glass-hero')) customElements.define('glass-hero', GlassHero);
