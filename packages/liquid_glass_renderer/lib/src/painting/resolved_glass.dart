import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';

/// What a layer of some settings draws under a theme (`resolveGlass`), for
/// real and fake glass alike.
///
/// `optics` are the layer's; a lifted lens's change with its short side,
/// which its `lens` law gives once the layer knows it. `appearance` is the
/// face every shape wears with its own tint, and `shadows` the shadows every
/// shape casts.
@internal
typedef ResolvedGlass = ({
  GlassOptics optics,
  GlassOpticsLaw? lens,
  GlassAppearance appearance,
  List<ShapeShadow> shadows,
});
