import 'package:apple_liquid_glass/src/motion/animation/frame_cadence.dart';
import 'package:flutter/widgets.dart';

/// Runs the app's frame cadence while it is in the tree and tells it the
/// scrolls below.
///
/// On a fast display the app then draws about 60 frames a second while
/// nothing fast moves, and every vsync while a scroll below
/// this widget or a finger moves fast, or while a motion that needs the
/// full rate (`Motion.needsFullFrameRate`) moves. A scroll outside any
/// such scope stays at the lower rate. The cadence runs while any scope is
/// in the tree, and a scroll below nested scopes counts once.
///
/// UIKit: ProMotion's adaptive refresh rate, which UIKit's scrolls and
/// animations raise (`CAFrameRateRange`). Flutter has no counterpart.
///
/// See also:
///
///  * `Motion.needsFullFrameRate`, how a motion asks for the full rate.
///  * `MotionClockScope`, which gives a subtree its clock.
class const FrameCadenceScope({
  /// The subtree whose scrolls the cadence hears.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Runs the cadence for [child].
  this;

  @override
  State<FrameCadenceScope> createState() => _FrameCadenceScopeState();
}

class _FrameCadenceScopeState() extends State<FrameCadenceScope> {
  @override
  void initState() {
    super.initState();
    FrameCadence.instance.start();
  }

  @override
  void dispose() {
    FrameCadence.instance.stop();
    super.dispose();
  }

  // The outermost scope reports: a scroll bubbles through every scope.
  bool _scrolled(ScrollUpdateNotification notification) {
    if (context.getInheritedWidgetOfExactType<_Cadenced>() != null) {
      return false;
    }
    if (notification.scrollDelta case final delta?) {
      FrameCadence.instance.scrolled(
        delta,
        notification.metrics.devicePixelRatio,
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => _Cadenced(
    child: NotificationListener<ScrollUpdateNotification>(
      onNotification: _scrolled,
      child: widget.child,
    ),
  );
}

class const _Cadenced({required super.child}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_Cadenced oldWidget) => false;
}
