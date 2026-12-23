import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// A container a finger moves through the scroll view inside it, as a sheet
/// or a zoomed page moves: what that scroll view's drags ask of it.
///
/// A delta is the scroll's user offset: positive where the finger moves
/// toward the content's start, down on a list that starts at its top.
@internal
abstract interface class ScrollHandoff() {
  /// Whether a drag of the scroll view at [position] that the container
  /// does not hold yet moves the container by [delta] in place of the
  /// content; [begins] for the drag's first move.
  bool takes(ScrollPosition position, double delta, {required bool begins});

  /// Whether the container goes on holding a drag it holds as the finger
  /// moves by [delta]; once it lets go, the content scrolls by [delta].
  bool keeps(double delta);

  /// Moves the container by [delta] of a drag it holds; false once the
  /// container no longer follows the drag.
  bool dragBy(double delta);

  /// The drag the container held ended at [velocity], the scroll's, in
  /// pixels a second: 0 when it was cancelled or let go.
  void release(double velocity);

  /// Whether a scroll view whose content fits still takes drags, to hand
  /// them on.
  bool get takesShortContent;
}

/// The controller of the scroll views inside a [ScrollHandoff]: their
/// drags move the container where it takes them.
@internal
class ScrollHandoffController(final ScrollHandoff handoff)
    extends ScrollController {
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _HandoffPosition(
    handoff: handoff,
    physics:
        physics is NeverScrollableScrollPhysics || !handoff.takesShortContent
        ? physics
        : physics.applyTo(const AlwaysScrollableScrollPhysics()),
    context: context,
    oldPosition: oldPosition,
  );
}

class _HandoffPosition({
  required final ScrollHandoff handoff,
  required super.physics,
  required super.context,
  super.oldPosition,
}) extends ScrollPositionWithSingleContext {
  bool _holds = false;
  bool _begins = false;

  @override
  Drag drag(DragStartDetails details, VoidCallback dragCancelCallback) {
    _begins = true;
    return super.drag(details, dragCancelCallback);
  }

  @override
  void applyUserOffset(double delta) {
    final begins = _begins;
    if (delta != 0) _begins = false;
    if (_holds && !handoff.keeps(delta)) {
      _holds = false;
      handoff.release(0);
      super.applyUserOffset(delta);
      return;
    }
    if (_holds || handoff.takes(this, delta, begins: begins)) {
      _holds = handoff.dragBy(delta);
      return;
    }
    super.applyUserOffset(delta);
  }

  @override
  void goBallistic(double velocity) {
    if (_holds) {
      _holds = false;
      handoff.release(velocity);
      super.goBallistic(0);
      return;
    }
    super.goBallistic(velocity);
  }

  @override
  void dispose() {
    if (_holds) handoff.release(0);
    super.dispose();
  }
}
