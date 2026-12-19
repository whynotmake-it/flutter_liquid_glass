import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_settings.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_place.dart';
import 'package:liquid_glass_renderer/src/widgets/glass_host.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';

/// Where glass built at one place of the tree draws: on its nearest
/// `LiquidGlassLayer`, in the `LiquidGlassBlendGroup` between the two if
/// there is one.
///
/// Glass draws where the tree puts it, on the nearest layer above it. Glass
/// of two kinds that each fuse only among themselves, as iOS 27 fuses the
/// clear and the regular glass of one container apart, takes two layers,
/// the one nested in the other: [maybeOf] takes the outer layer's place
/// between the two, and [wrap] has glass below the inner layer draw there,
/// with the outer layer's glass.
///
/// The glass [wrap] holds must lie below where the place was taken, as
/// glass lies below its layer.
@immutable
final class LiquidGlassPlace {
  const LiquidGlassPlace._({
    required this._place,
    required this._optics,
    required this._defaultAppearance,
    required this._shadows,
    required this._fake,
    required this._settings,
  });

  final DrawnPlace _place;
  final GlassOptics _optics;
  final GlassAppearance _defaultAppearance;
  final List<ShapeShadow> _shadows;
  final bool _fake;
  final LiquidGlassSettings? _settings;

  /// Where glass built at [context] draws, or null where there is no layer
  /// above it or it lies inside the body of another glass, which draws it on
  /// a layer of its own; [context] rebuilds when it changes.
  static LiquidGlassPlace? maybeOf(BuildContext context) {
    final place = GlassHost.of(context)?.place;
    if (place is! DrawnPlace) return null;
    final scope = LiquidGlassRenderScope.of(context);
    return LiquidGlassPlace._(
      place: place,
      optics: scope.settings,
      defaultAppearance: scope.defaultAppearance,
      shadows: scope.shadows,
      fake: scope.fake,
      settings: LayerGlass.maybeOf(context)?.settings,
    );
  }

  /// [child], whose glass draws at this place.
  Widget wrap(Widget child) {
    final settings = _settings;
    return LiquidGlassRenderScope(
      settings: _optics,
      defaultAppearance: _defaultAppearance,
      shadows: _shadows,
      fake: _fake,
      child: GlassHost(
        place: _place,
        child: settings == null
            ? child
            : LayerGlass(settings: settings, child: child),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassPlace &&
      other._place == _place &&
      other._optics == _optics &&
      other._defaultAppearance == _defaultAppearance &&
      listEquals(other._shadows, _shadows) &&
      other._fake == _fake &&
      other._settings == _settings;

  @override
  int get hashCode => Object.hash(
    _place,
    _optics,
    _defaultAppearance,
    Object.hashAll(_shadows),
    _fake,
    _settings,
  );
}
