import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer_example/playground/scenes/draggable_glass.dart';

/// Shapes of one glass with tints of their own, in one blend group.
///
/// A tint is a shape's own, so tinted glass shares the layer's one read of
/// what lies under it, and the tints blend where the shapes merge, as iOS 27
/// fuses tinted members of one glass container. Glass of another style
/// would go on a layer of its own and not fuse.
class ColorsScene extends StatelessWidget {
  const ColorsScene({required this.blend, super.key});

  final ValueListenable<double> blend;

  static const _swatches = [
    (
      label: 'Plain',
      offset: Offset(-50, -50),
      glyph: Color(0xFF000000),
      tint: null,
    ),
    (
      label: 'Blue',
      offset: Offset(50, -50),
      glyph: Color(0xFFFFFFFF),
      tint: Color(0xFF0A84FF),
    ),
    (
      label: 'Orange',
      offset: Offset(-50, 50),
      glyph: Color(0xFFFFFFFF),
      tint: Color(0xFFFF9F0A),
    ),
    (
      label: 'Green',
      offset: Offset(50, 50),
      glyph: Color(0xFFFFFFFF),
      tint: Color(0xFF30D158),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final center = constraints.biggest.center(Offset.zero);
        return ValueListenableBuilder(
          valueListenable: blend,
          builder: (context, blend, shapes) =>
              LiquidGlassBlendGroup(blend: blend, child: shapes!),
          child: Stack(
            children: [
              for (final swatch in _swatches)
                DraggableGlass(
                  center: center,
                  offset: swatch.offset,
                  size: const Size.square(108),
                  shape: const LiquidOval(),
                  tint: swatch.tint,
                  child: Text(
                    swatch.label,
                    style: TextStyle(
                      color: swatch.glyph,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
