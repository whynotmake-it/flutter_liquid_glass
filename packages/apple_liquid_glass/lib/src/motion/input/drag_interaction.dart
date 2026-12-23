import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Details of a drag at one input.
///
/// See also:
///
///  * [DragInteraction], whose callbacks hear them.
///  * `PanVelocityTracker`, which measures the velocity of a release.
@immutable
final class const DragInteractionDetails({
  /// The input's motion time.
  required final double time,

  /// The travel since the slop, along the drag's axis when it has one.
  required final Offset translation,

  /// The finger's velocity at the release, in logical pixels per second;
  /// zero before it.
  required final Offset velocity,

  /// Whether the finger stayed still before the release
  /// ([PointerUpInput.heldStill]); false before it.
  final bool heldStill = false,
}) {
  /// Describes a drag at [time].
  this;
}

/// A finger dragging past a slop.
///
/// UIKit: `UIPanGestureRecognizer`. SwiftUI: `DragGesture`. Flutter:
/// `PanGestureRecognizer`.
///
/// Travel counts from past the slop. The drag holds the touch once it
/// starts, unless a scroll view around the region scrolls along its
/// [axis]. With [followsTextDirection], a right-to-left touch is heard
/// mirrored, so the travel follows the reading direction. Feed the travel
/// to a `RubberBand` and a release to a `Projection`.
///
/// A drag that scales the box its region lies in, as a sheet does under the
/// finger, measures in [global] coordinates.
///
/// See also:
///
///  * [DragInteractionDetails], what its callbacks hear.
///  * `FollowInteraction`, which hears a pointer without claiming it.
///  * `PanVelocityTracker`, the velocity a lift reports.
class DragInteraction({
  super.role,

  /// The axis the drag follows, or null for any direction.
  final Axis? axis,

  /// How far the finger travels before the drag starts, once the arena
  /// gave the region the touch ([PointerAcceptedInput]).
  final double slop = InteractionSession.panHysteresis,

  /// Whether the drag takes touches from the controls inside its region
  /// ([Interaction.contendsWithControls]): while another gesture still
  /// competes for the touch, it starts past the farther of [slop] and the
  /// arena's slop.
  @override final bool contendsWithControls = false,

  /// Whether the drag measures the finger in global coordinates
  /// ([PointerDownInput.globalPosition]) instead of its region's: for a region
  /// drawn scaled, whose scale at the touch would scale the travel.
  ///
  /// A region that only moves needs none: the drag keeps the coordinates the
  /// region had when the finger touched it.
  ///
  /// Global positions are not mirrored.
  final bool global = false,

  /// Whether the travel follows the reading direction: the drag hears its
  /// touch through the touch's [PointerDownInput.readingMirror], region
  /// positions only.
  final bool followsTextDirection = false,

  /// Called when the drag starts.
  final ValueChanged<DragInteractionDetails>? onStart,

  /// Called on every move of a started drag.
  final ValueChanged<DragInteractionDetails>? onUpdate,

  /// Called on the release of a started drag.
  final ValueChanged<DragInteractionDetails>? onEnd,

  /// Called when a started drag ends without a release, with the time.
  final void Function(double t)? onCancel,
}) extends Interaction {
  /// Creates a drag along [axis], or free when [axis] is null, past
  /// [InteractionSession.panHysteresis].
  this;

  int? _pointer;
  Offset _origin = Offset.zero;
  ReadingMirror _mirror = ReadingMirror.none;
  bool _started = false;
  bool _accepted = false;
  Set<Axis> _scrollAxes = const {};

  @override
  bool get dragged => _started;

  @override
  Set<Axis> get dragAxes => switch (axis) {
    final axis? => {axis},
    null => const {Axis.horizontal, Axis.vertical},
  };

  // The slop the drag started past: winning the arena later does not
  // shorten a travel that is already under way.
  double? _startSlop;
  double _arenaSlop = 0;

  double get _slop {
    if (_startSlop case final started?) return started;
    return _accepted || !contendsWithControls
        ? slop
        : math.max(slop, _arenaSlop);
  }

  Offset _at(Offset local, Offset globalPosition) =>
      global ? globalPosition : local;

  Offset _along(Offset delta) => switch (axis) {
    Axis.horizontal => Offset(delta.dx, 0),
    Axis.vertical => Offset(0, delta.dy),
    null => delta,
  };

  Offset _travel(Offset at) {
    final delta = _along(at - _origin);
    final distance = delta.distance;
    if (distance <= _slop) return Offset.zero;
    return delta * ((distance - _slop) / distance);
  }

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        if (_pointer != null || !accepts(input)) return InteractionUpdate.none;
        _pointer = input.pointer;
        _started = false;
        _accepted = false;
        _startSlop = null;
        _arenaSlop = input.arenaSlop;
        _scrollAxes = input.scrollAxes;
        _mirror = followsTextDirection
            ? input.readingMirror
            : ReadingMirror.none;
        final local = _mirror.map(input);
        _origin = _at(local.position, local.globalPosition);
        return InteractionUpdate.none;
      case PointerAcceptedInput() when input.pointer == _pointer:
        _accepted = true;
        return InteractionUpdate.none;
      case PointerMoveInput() when input.pointer == _pointer:
        final local = _mirror.map(input);
        final at = _at(local.position, local.globalPosition);
        final travel = _travel(at);
        final details = DragInteractionDetails(
          time: input.time,
          translation: travel,
          velocity: Offset.zero,
        );
        if (!_started) {
          if (travel == Offset.zero) return InteractionUpdate.none;
          _started = true;
          _startSlop = _slop;
          onStart?.call(details);
          final holds = axis == null || !_scrollAxes.contains(axis);
          return InteractionUpdate(verdict: holds ? .recognized : .none);
        }
        onUpdate?.call(details);
        return InteractionUpdate.none;
      case PointerUpInput() when input.pointer == _pointer:
        final started = _started;
        _pointer = null;
        _started = false;
        if (!started) return const InteractionUpdate(fails: true);
        final local = _mirror.map(input);
        onEnd?.call(
          DragInteractionDetails(
            time: input.time,
            translation: _travel(_at(local.position, local.globalPosition)),
            velocity: _along(global ? local.globalVelocity : local.velocity),
            heldStill: input.heldStill,
          ),
        );
        return InteractionUpdate.none;
      case PointerCancelInput() when input.pointer == _pointer:
        final started = _started;
        _pointer = null;
        _started = false;
        if (started) onCancel?.call(input.time);
        return const InteractionUpdate(fails: true);
      default:
        return InteractionUpdate.none;
    }
  }
}
