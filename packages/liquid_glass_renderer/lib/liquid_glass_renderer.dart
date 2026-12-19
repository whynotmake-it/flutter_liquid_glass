/// Liquid glass for Flutter: what an app needs to put glass on screen, in
/// one import.
///
/// `painting` describes glass as values (shapes, settings, color models,
/// shadows) and `widgets` puts it in the tree (`LiquidGlass`,
/// `LiquidGlassLayer`, `LiquidGlassBlendGroup`, `LiquidGlassTheme`).
///
/// Those who build on the renderer import one more library by name:
/// `rendering`, the backdrop filter layer and its render object and bent
/// content.
library;

export 'painting.dart';
export 'widgets.dart';
