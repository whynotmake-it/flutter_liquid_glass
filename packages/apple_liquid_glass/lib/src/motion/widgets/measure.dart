import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/widgets/resolve.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Tells [onSize] the size layout gave [child], in the frame that laid it
/// out, before paint: a motion that sizes itself from its content, such as
/// a menu card from its rows or a sheet from its fitted content, commands
/// from it in that frame and draws the new size at once.
///
/// [onSize] hears the frame's time, on the clock of the motions around it
/// (`MotionClockScope`), and the new size after the first layout and after
/// each layout that changes the size. It runs in the frame's resolve phase:
/// it may command motions and mark layout, which is laid out again in that
/// frame, and must not rebuild.
///
/// SwiftUI: `onGeometryChange(for:of:action:)`. Flutter:
/// `SizeChangedLayoutNotifier`, which tells a frame later.
///
/// See also:
///
///  * `MotionDriven`, which may lay out from the size in the same frame.
///  * [SizeChangedLayoutNotifier], which tells a frame later.
class const MotionMeasure({
  /// Hears the frame's time and the size of [child].
  required final void Function(double t, Size size) onSize,
  super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Reports the size of [child] to [onSize].
  this;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasure(onSize, MotionClockScope.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasure).onSize = onSize;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      ObjectFlagProperty<void Function(double t, Size size)>.has(
        'onSize',
        onSize,
      ),
    );
  }
}

class _RenderMeasure(
  var void Function(double t, Size size) onSize,
  final MotionClock _clock,
) extends RenderProxyBox with MotionResolveHost {
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    if (size != _reported) scheduleResolve();
  }

  @override
  void resolve() {
    if (size == _reported) return;
    _reported = size;
    onSize(_clock.now, size);
  }
}
