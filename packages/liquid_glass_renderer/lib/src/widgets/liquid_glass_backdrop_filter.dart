import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/rendering/render_backdrop_filter.dart';

/// Applies [effect] to what is painted under it, within its own bounds, and
/// paints [child] over that: what a [BackdropFilter] inside a [ClipRect]
/// draws.
///
/// Where the app installed the frame's composer
/// (`installLiquidGlassComposer`, from `composer.dart`), the effect is drawn
/// from a copy of the layers under it wherever the composer can draw them
/// again, so the frame keeps clear of the offscreen pass Impeller renders a
/// whole frame in for any backdrop filter; it reads the backdrop as a
/// [BackdropFilter] does without the composer, under a texture, a platform
/// view or a layer type the composer does not know, and where it is scaled
/// or turned. A frost drawn over a copy is near Impeller's blur, not equal
/// to it.
///
/// It filters its own bounds, where a [BackdropFilter] filters everything
/// inside the clip around it; a clip above it, such as a [ClipRRect], cuts
/// it further. Filters that read their backdrop share no read the way a
/// [BackdropGroup] shares one: with the composer they read copies, which
/// filters that lie together share.
///
/// The effect is a frost ([LiquidGlassFilterEffect.frost]), an image
/// filter ([LiquidGlassFilterEffect.image]) or a fragment shader of the
/// app's ([LiquidGlassFilterEffect.shader]), which is drawn from copies
/// wherever the composer can, as the screen's own backdrop would show it;
/// the band of a scroll edge is its holder's, which paints the band's
/// fade.
class LiquidGlassBackdropFilter extends SingleChildRenderObjectWidget {
  /// Creates a filter of [effect] under [child], composited by [blendMode],
  /// drawn while [enabled].
  const LiquidGlassBackdropFilter({
    required this.effect,
    this.blendMode = BlendMode.srcOver,
    this.enabled = true,
    super.child,
    super.key,
  });

  /// What the filter does to what lies under it.
  final LiquidGlassFilterEffect effect;

  /// How the filtered backdrop composites over the backdrop, as
  /// [BackdropFilter.blendMode] does.
  final BlendMode blendMode;

  /// Whether the filter is drawn: false paints [child] alone, as
  /// [BackdropFilter.enabled] does.
  final bool enabled;

  @override
  RenderLiquidGlassBackdropFilter createRenderObject(BuildContext context) =>
      RenderLiquidGlassBackdropFilter(
        effect: effect,
        blendMode: blendMode,
        enabled: enabled,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLiquidGlassBackdropFilter renderObject,
  ) {
    renderObject
      ..effect = effect
      ..blendMode = blendMode
      ..enabled = enabled;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<LiquidGlassFilterEffect>('effect', effect))
      ..add(
        EnumProperty<BlendMode>(
          'blendMode',
          blendMode,
          defaultValue: BlendMode.srcOver,
        ),
      )
      ..add(
        FlagProperty('enabled', value: enabled, ifFalse: 'disabled'),
      );
  }
}
