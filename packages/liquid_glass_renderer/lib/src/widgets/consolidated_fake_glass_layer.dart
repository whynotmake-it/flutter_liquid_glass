import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/resolved_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_render_link.dart';
import 'package:liquid_glass_renderer/src/widgets/glass_pixel_ratio.dart';
import 'package:meta/meta.dart';

@internal
class ConsolidatedFakeGlassLayer extends SingleChildRenderObjectWidget {
  const ConsolidatedFakeGlassLayer({
    required this.link,
    required this.settings,
    required this.lens,
    required this.defaultAppearance,
    required this.shadows,
    required this.field,
    required super.child,
    super.key,
  });

  final GeometryRenderLink link;
  final GlassOptics settings;
  final GlassLensLaw? lens;
  final GlassAppearance defaultAppearance;
  final List<ShapeShadow> shadows;
  final LiquidGlassField? field;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderConsolidatedFakeGlassLayer(
        devicePixelRatio: glassDevicePixelRatioOf(context),
        link: link,
        settings: settings,
        defaultAppearance: defaultAppearance,
        defaultShadows: shadows,
      )
      ..lens = lens
      ..field = field;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderConsolidatedFakeGlassLayer renderObject,
  ) {
    renderObject
      ..devicePixelRatio = glassDevicePixelRatioOf(context)
      ..link = link
      ..lens = lens
      ..settings = settings
      ..defaultAppearance = defaultAppearance
      ..defaultShadows = shadows
      ..field = field;
  }
}
