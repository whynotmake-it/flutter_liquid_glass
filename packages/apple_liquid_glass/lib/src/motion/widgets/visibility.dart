import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shows or hides [child] as a listenable value changes, without building.
///
/// UIKit: `isHidden` and `isUserInteractionEnabled` on a view. SwiftUI: an
/// `opacity(0)` with `allowsHitTesting(false)` and
/// `accessibilityHidden(true)`. Flutter: `Visibility` whose `visible` is a
/// listenable.
///
/// While [visible] is false the child is not painted, takes no hits and
/// contributes no semantics, unless [maintainPaint], [maintainInteractivity]
/// or [maintainSemantics] keeps that part; semantics kept for a child that
/// takes no hits offer no actions, as under `IgnorePointer`. The child stays
/// built and laid out either way, so switching costs a paint and a
/// semantics update, never a build or a layout. Several of them in a
/// `Stack`, given values that select one each (such as `MotionSelection`s of
/// one state), switch between subtrees: the shown one is chosen when the
/// frame paints, so a value the frame's resolve phase changes shows in that
/// frame.
///
/// Focus and tickers are not affected: a hidden child keeps a focused node
/// and runs its animations. Under a muted `TickerMode` it stops following
/// [visible] and reads it again when the ticker runs.
///
/// See also:
///
///  * `MotionTransition`, which fades rather than switches.
///  * [Visibility], the Flutter widget it stands in for.
class const MotionVisibility({
  /// Whether the child is shown.
  required final ValueListenable<bool> visible,

  /// Whether a hidden child is still painted.
  final bool maintainPaint = false,

  /// Whether a hidden child still takes hits.
  final bool maintainInteractivity = false,

  /// Whether a hidden child still contributes semantics.
  final bool maintainSemantics = false,
  super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Shows [child] while [visible] is true.
  this;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderVisibility(
    visible,
    maintainPaint: maintainPaint,
    maintainInteractivity: maintainInteractivity,
    maintainSemantics: maintainSemantics,
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final visibility = renderObject as _RenderVisibility;
    visibility.visible = visible;
    visibility.maintainPaint = maintainPaint;
    visibility.maintainInteractivity = maintainInteractivity;
    visibility.maintainSemantics = maintainSemantics;
    visibility.following = followsMotion(context);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<ValueListenable<bool>>('visible', visible))
      ..add(
        FlagProperty(
          'maintainPaint',
          value: maintainPaint,
          ifTrue: 'maintains paint',
        ),
      )
      ..add(
        FlagProperty(
          'maintainInteractivity',
          value: maintainInteractivity,
          ifTrue: 'maintains interactivity',
        ),
      )
      ..add(
        FlagProperty(
          'maintainSemantics',
          value: maintainSemantics,
          ifTrue: 'maintains semantics',
        ),
      );
  }
}

class _RenderVisibility(
  var ValueListenable<bool> _visible, {
  required var bool _maintainPaint,
  required var bool _maintainInteractivity,
  required var bool _maintainSemantics,
}) extends RenderProxyBox with RenderMotionFollowMixin {
  this : _shown = _visible.value {
    motionFollow.hear([(_visible, _changed)]);
  }

  ValueListenable<bool> get visible => _visible;
  set visible(ValueListenable<bool> value) {
    if (identical(value, _visible)) return;
    _visible = value;
    motionFollow.hear([(value, _changed)]);
    _changed();
  }

  bool get maintainPaint => _maintainPaint;
  set maintainPaint(bool value) {
    if (value == _maintainPaint) return;
    _maintainPaint = value;
    markNeedsPaint();
  }

  bool get maintainInteractivity => _maintainInteractivity;
  set maintainInteractivity(bool value) {
    if (value == _maintainInteractivity) return;
    _maintainInteractivity = value;
    markNeedsSemanticsUpdate();
  }

  bool get maintainSemantics => _maintainSemantics;
  set maintainSemantics(bool value) {
    if (value == _maintainSemantics) return;
    _maintainSemantics = value;
    markNeedsSemanticsUpdate();
  }

  bool _shown;

  void _changed() {
    final shown = _visible.value;
    if (shown == _shown) return;
    _shown = shown;
    if (!_maintainPaint) markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_shown || _maintainPaint) super.paint(context, offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!_shown && !_maintainInteractivity) return false;
    return super.hitTest(result, position: position);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_shown || _maintainSemantics) super.visitChildrenForSemantics(visitor);
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isBlockingUserActions = !_shown && !_maintainInteractivity;
  }
}
