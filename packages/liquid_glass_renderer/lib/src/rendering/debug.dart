import 'package:flutter/foundation.dart';

/// Whether to paint the liquid glass geometry texture for debugging purposes.
///
/// When enabled, geometry textures will be drawn directly instead of the
/// liquid glass effect.
///
/// Always `false` outside debug builds.
@pragma('vm:platform-const-if', !kDebugMode)
bool debugPaintLiquidGlassGeometry = false;

/// Whether the final shader lights glowing shapes in its glow slots
/// (`FinalShaderVariant.glowSlots`); false paints every glow over the glass,
/// for tests that hold the two to each other.
///
/// Always `true` outside debug builds.
@pragma('vm:platform-const-if', !kDebugMode)
bool debugGlassGlowsInShader = true;
