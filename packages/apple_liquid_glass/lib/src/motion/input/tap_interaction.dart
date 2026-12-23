import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/travel_limit.dart';
import 'package:flutter/gestures.dart';

/// Taps in a row.
///
/// UIKit: `UITapGestureRecognizer`. SwiftUI: `TapGesture`. Flutter:
/// `TapGestureRecognizer` and `DoubleTapGestureRecognizer`.
///
/// See also:
///
///  * `PressInteraction`, a press that highlights and activates.
///  * `LongPressInteraction`, a press held still.
class TapInteraction({
  super.role,

  /// How many taps make the gesture.
  final int count = 1,

  /// How far a finger may stray from where the first tap landed: while
  /// it taps, and where a later tap lands.
  final TravelLimit slop = TravelLimit.touchSlop,
  double? interval,

  /// Called when the taps complete, or on an activation input, with the
  /// time.
  final void Function(double t)? onTap,
}) extends Interaction {
  /// Creates a tap of [count] taps, each within [slop] of the first and
  /// [interval] seconds of the last; the interval defaults to Flutter's
  /// `kDoubleTapTimeout`.
  this : interval = interval ?? kDoubleTapTimeout.inMicroseconds / 1e6;

  /// The longest pause between taps, in seconds.
  final double interval;

  PointerDownInput? _down;
  Offset _first = Offset.zero;
  int _taps = 0;
  double? _due;

  @override
  double? get nextDue => _due;

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.activation};

  @override
  InteractionUpdate handle(InteractionInput input) {
    final down = _down;
    switch (input) {
      case PointerDownInput():
        if (down != null || !accepts(input)) return InteractionUpdate.none;
        if (_taps > 0 &&
            slop.strays(
              input,
              origin: _first,
              position: input.position,
              regionBox: Offset.zero & input.regionSize,
            )) {
          _taps = 0;
        }
        if (_taps == 0) _first = input.position;
        _down = input;
        _due = null;
        return InteractionUpdate.none;
      case PointerMoveInput()
          when down != null && input.pointer == down.pointer:
        if (!slop.strays(
          down,
          origin: _first,
          position: input.position,
          regionBox: input.regionBox,
        )) {
          return InteractionUpdate.none;
        }
        _down = null;
        _taps = 0;
        return const InteractionUpdate(fails: true);
      case PointerUpInput() when input.pointer == down?.pointer:
        _down = null;
        if (++_taps < count) {
          _due = input.time + interval;
          return const InteractionUpdate(verdict: .claimed);
        }
        _taps = 0;
        onTap?.call(input.time);
        return InteractionUpdate.activated(input, verdict: .recognized);
      case PointerCancelInput() when input.pointer == down?.pointer:
        _down = null;
        _taps = 0;
        return const InteractionUpdate(fails: true);
      case ActivateInput():
        onTap?.call(input.time);
        return InteractionUpdate.activated(input);
      default:
        return InteractionUpdate.none;
    }
  }

  @override
  InteractionUpdate advance(double time) {
    final due = _due;
    if (due == null || time < due) return InteractionUpdate.none;
    _due = null;
    _taps = 0;
    return const InteractionUpdate(fails: true);
  }
}
