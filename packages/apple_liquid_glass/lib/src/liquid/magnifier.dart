import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/widgets.dart';

/// The liquid renderers' magnifier: the renderer's backdrop filter, so
/// where the frame's composer is installed it filters a copy of what lies
/// under it, planned with the frame's other reads.
///
/// The filter covers the body alone, so its copy holds the body and what
/// the magnification reads around it, not the whole overlay it stands in.
class const LiquidMagnifier({
  /// What to magnify.
  required final GlassMagnifierDetails details,
  super.key,
}) extends StatelessWidget {
  /// The magnifier [details] describes.
  this;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: details.clipper,
    child: CustomSingleChildLayout(
      delegate: _OnBody(details.frame),
      child: MotionDriven(
        template: () => LiquidGlassBackdropFilter(
          effect: LiquidGlassFilterEffect.image(
            details.filter,
            reach: details.reach,
          ),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

/// Lays its child over the bounds of [frame]'s body as drawn, which the
/// magnifier's clip cuts to.
final class _OnBody(final ValueListenable<GlassFrame> frame)
    extends SingleChildLayoutDelegate {
  this : super(relayout: frame);

  Rect _bodyIn(Size box) => GlassBody.of(frame.value, box).drawnRect;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(_bodyIn(constraints.biggest).size);

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      _bodyIn(size).topLeft;

  @override
  bool shouldRelayout(_OnBody oldDelegate) => oldDelegate.frame != frame;
}
