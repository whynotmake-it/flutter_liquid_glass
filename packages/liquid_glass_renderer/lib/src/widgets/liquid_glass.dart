import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shape_frame.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_shape.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';

/// A glass [shape] behind [child], drawn as the glass of the nearest
/// `LiquidGlassLayer` above it, which there must be, and fused with its
/// neighbours where a `LiquidGlassBlendGroup` lies between them.
///
/// Its look is its layer's; [tint] is its own. The child is clipped to the
/// shape as [clipBehavior] says, and fades with the glass
/// (`LiquidGlassVisibility`).
class LiquidGlass extends StatelessWidget {
  /// A glass [shape] behind [child].
  const LiquidGlass({
    required this.child,
    required LiquidShape this.shape,
    this.tint,
    this.clipBehavior = Clip.hardEdge,
    super.key,
  }) : frame = null;

  /// A shape whose geometry, tint, visibility and glow follow [frame]: each
  /// frame it notifies is written into the shape's render objects without a
  /// build or a layout.
  const LiquidGlass.live({
    required ValueListenable<LiquidGlassShapeFrame> this.frame,
    required this.child,
    this.clipBehavior = Clip.hardEdge,
    super.key,
  }) : shape = null,
       tint = null;

  /// The outline of the glass; a live shape takes its frame's.
  final LiquidShape? shape;

  /// The color the glass is tinted with, its alpha how strongly, or null for
  /// none; a live shape takes its frame's. A grey and a colored tint are
  /// different looks among a layer's three.
  final Color? tint;

  /// How the child is clipped to the shape.
  final Clip clipBehavior;

  /// The frames of a live shape.
  final ValueListenable<LiquidGlassShapeFrame>? frame;

  /// What the glass lies behind.
  final Widget child;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('shape', shape, defaultValue: null))
      ..add(ColorProperty('tint', tint, defaultValue: null))
      ..add(
        EnumProperty('clipBehavior', clipBehavior, defaultValue: Clip.hardEdge),
      )
      ..add(DiagnosticsProperty('frame', frame, defaultValue: null));
  }

  @override
  Widget build(BuildContext context) {
    if (!LayerGlass.isAbove(context)) throw noLiquidGlassLayerError(context);
    return switch (frame) {
      final frame? => RawGlass.live(
        frame: frame,
        clipBehavior: clipBehavior,
        child: child,
      ),
      null => RawGlass(
        shape: shape!,
        tint: tint,
        clipBehavior: clipBehavior,
        child: child,
      ),
    };
  }
}
