/// Liquid glass for Flutter: what an app needs to put glass on screen, in
/// one import.
///
/// `painting` describes glass as values (shapes, settings, color models,
/// shadows) and `widgets` puts it in the tree (`LiquidGlass`,
/// `LiquidGlassLayer`, `LiquidGlassBlendGroup`, `LiquidGlassTheme`).
///
/// Those who build on the renderer import two more libraries by name:
/// `rendering`, the backdrop filter layer and its render object and bent
/// content, and `composer`, the frame's composer, which is off until it is
/// installed, and the report of what a frame's glass took.
library;

export 'painting.dart';
export 'widgets.dart';
