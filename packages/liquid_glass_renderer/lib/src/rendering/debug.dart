import 'package:flutter/foundation.dart';

/// Whether to paint the liquid glass geometry texture for debugging purposes.
///
/// When enabled, geometry textures will be drawn directly instead of the
/// liquid glass effect.
///
/// Always `false` outside debug builds.
@pragma('vm:platform-const-if', !kDebugMode)
bool debugPaintLiquidGlassGeometry = false;

/// Whether glass draws with the final shader variant of its color model
/// family; false draws every glass with the general one, for tests that
/// hold the variants to it.
///
/// Always `true` outside debug builds.
@pragma('vm:platform-const-if', !kDebugMode)
bool debugGlassShaderVariants = true;
