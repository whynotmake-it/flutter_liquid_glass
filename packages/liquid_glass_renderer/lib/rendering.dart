/// What a widget library builds on beside the widgets: a backdrop filter
/// layer and its render object, bent content and the geometry debug flag.
///
/// `LiquidGlassBackdropFilterLayer` is a
/// backdrop filter that a frame's composer (`composer.dart`) can draw from a
/// copy of what lies under it, which `RenderLiquidGlassBackdropFilter` paints
/// under its child, and `LiquidGlassBentContent` paints what lies
/// over a glass shape bent at its rim, as a lifted iOS lens shows what it
/// selects. `LiquidGlassSeededMaskLayer` fades what it holds as shader masks
/// do, and keeps the fill of what reads the backdrop inside it.
/// `LiquidGlassGroundLayer` fills a page, a sheet or a card with an opaque
/// color, and tells the composer that nothing below it shows there, so glass
/// over it moves along with it as it was drawn.
/// `debugPaintLiquidGlassGeometry` paints the geometry in place of the glass.
///
/// Where no composer is installed, every glass and every backdrop filter
/// layer reads its own backdrop, as a `BackdropFilter` does. The backdrop
/// glass shows is never a frame late.
library;

export 'src/rendering/backdrop_filter_layer.dart'
    show LiquidGlassBackdropFilterHost, LiquidGlassBackdropFilterLayer;
export 'src/rendering/bent_content.dart' show LiquidGlassBentContent;
export 'src/rendering/debug.dart' show debugPaintLiquidGlassGeometry;
export 'src/rendering/ground_layer.dart' show LiquidGlassGroundLayer;
export 'src/rendering/render_backdrop_filter.dart'
    show RenderLiquidGlassBackdropFilter;
export 'src/rendering/seeded_mask_layer.dart'
    show LiquidGlassMaskFade, LiquidGlassSeededMaskLayer;
