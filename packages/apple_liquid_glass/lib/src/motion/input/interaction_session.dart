import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_values.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// What a session made of an input: whether the region holds or gives up
/// the touch, and the interactions' events.
///
/// See also:
///
///  * [InteractionSession], which makes it.
///  * [InteractionUpdate], the answer of one interaction.
@immutable
final class const SessionOutput({
  /// What the region does with the touch in the gesture arena:
  /// [GestureDisposition.accepted] holds it against other gestures,
  /// [GestureDisposition.rejected] gives it up, null leaves it be.
  final GestureDisposition? disposition,

  /// What the interactions did, for haptics.
  final List<InteractionEvent> events = const [],
}) {
  /// Describes a session's answer.
  this;

  /// Nothing to do.
  static const SessionOutput none = SessionOutput();
}

/// One region's input policy without widgets: who hears which input when,
/// the scroll delay, claims and loss.
///
/// UIKit: `UIScrollView.delaysContentTouches` with a control's tracking.
/// SwiftUI: a gesture's priority in a scroll view. Flutter: the gesture
/// arena, without its timers.
///
/// A control or content hears a touch at once outside a scroll view and
/// [scrollDelay] after contact inside one, or sooner once the finger drags
/// along one of its [Interaction.dragAxes] that no scroll view around
/// scrolls; a gesture hears it at contact. A touch released while held back
/// is delivered with its release, so a quick tap still activates. A touch
/// that a scroll takes while held back never reaches content; one already
/// delivered is cancelled. When an interaction recognizes its gesture, the
/// others are cancelled for the rest of the touch. Claims of content are
/// ignored. A second pointer during a touch is rejected. Timed deliveries
/// come due at [nextDue] and run in [advance], so scroll timing replays from
/// recorded input.
/// Observers ([InteractionRole.observer]) hear every pointer they accept
/// at once, beside all of this, and are not cancelled when another gesture
/// takes the touch.
///
/// See also:
///
///  * [Interaction], what a session runs.
///  * [InteractionInput], what it takes.
///  * [SessionOutput], what it answers.
class InteractionSession(List<Interaction> interactions) {
  /// Creates a session over [interactions].
  this : interactions = List.unmodifiable(interactions) {
    _observers = [
      for (final i in this.interactions)
        if (i.role == InteractionRole.observer) i,
    ];
  }

  /// UIScrollView's delay before content hears a touch, in seconds.
  ///
  /// Measured: a list row held on the iOS 27 simulator highlights 0.155 to
  /// 0.166 s after the touch (lists passport, "Highlight timing").
  static const double scrollDelay = 0.15;

  /// UIKit's pan hysteresis, in points: how far a pan's finger travels
  /// before it begins, which the pan then takes out of its translation (a
  /// pan that begins at 15 points of travel reads 5).
  ///
  /// A drag starts past it by default (`DragInteraction.slop`), and a
  /// control held back for a scroll view hears a touch that drags this far
  /// along one of its [Interaction.dragAxes].
  ///
  /// Measured (sheets passport, "Spec - release").
  static const double panHysteresis = 10;

  /// The interactions; when two recognize on one input, the first wins.
  final List<Interaction> interactions;

  late final List<Interaction> _observers;
  final Map<int, List<Interaction>> _observing = {};
  final List<Interaction> _accepting = [];
  final Set<Interaction> _failed = {};
  final Set<Interaction> _cancelled = {};
  double _time = 0;
  final Map<Interaction, double> _held = {};
  PointerDownInput? _down;
  PointerMoveInput? _latest;
  bool _claimed = false;

  /// Whether nothing the interactions started is under way: no touch, no
  /// pointer an observer hears, and no held delivery or timed reaction due,
  /// a second tap's wait included.
  bool get isIdle => _down == null && _observing.isEmpty && nextDue == null;

  /// The time the next held delivery or timed reaction comes due, a
  /// reaction to hover between touches included.
  double? get nextDue {
    double? due;
    for (final at in _held.values) {
      due = earliestDue(due, at);
    }
    for (final interaction in interactions) {
      if (!_held.containsKey(interaction) &&
          !_cancelled.contains(interaction)) {
        due = earliestDue(due, interaction.nextDue);
      }
    }
    return due;
  }

  double _deliveryTime(Interaction interaction, PointerDownInput down) =>
      switch (interaction.role) {
        InteractionRole.gesture => down.contactTime,
        _ when down.scrollAxes.isEmpty => down.time,
        _ => down.contactTime + scrollDelay,
      };

  /// Answers a stamped pointer, keyboard, hover or accessibility input,
  /// first for the observers and then for the others.
  ///
  /// Every input that is not of a touch ([TouchInput]) reaches every
  /// interaction.
  SessionOutput handle(InteractionInput input) {
    final observed = observe(input);
    final output = track(input);
    if (observed.events.isEmpty) return output;
    return SessionOutput(
      disposition: output.disposition,
      events: [...observed.events, ...output.events],
    );
  }

  /// Runs the held deliveries and timed reactions due by [time], each at
  /// its own time.
  SessionOutput advance(double time) {
    _time = time;
    var output = SessionOutput.none;
    final down = _down;
    while (true) {
      Interaction? next;
      double? at;
      for (final MapEntry(:key, :value) in _held.entries) {
        if (value <= time && (at == null || value < at)) {
          next = key;
          at = value;
        }
      }
      if (next == null || at == null || down == null) break;
      _held.remove(next);
      output = _apply(output, next, next.handle(down.continued(time: at)));
      final latest = _latest;
      if (latest != null) {
        output = _apply(output, next, next.handle(latest.copyWith(time: at)));
      }
    }
    for (final interaction in interactions) {
      if (_held.containsKey(interaction) || _cancelled.contains(interaction)) {
        continue;
      }
      final due = interaction.nextDue;
      if (due != null && due <= time) {
        output = _apply(output, interaction, interaction.advance(time));
      }
    }
    return output;
  }

  // No scroll view takes a drag along an axis it does not scroll, so an
  // interaction that follows that drag has nothing left to wait for.
  SessionOutput _dragging(SessionOutput before, PointerMoveInput move) {
    final down = _down;
    if (down == null || _held.isEmpty) return before;
    final travel = move.position - down.position;
    bool dragsAlong(Axis axis) {
      if (down.scrollAxes.contains(axis)) return false;
      final (along, across) = switch (axis) {
        Axis.horizontal => (travel.dx.abs(), travel.dy.abs()),
        Axis.vertical => (travel.dy.abs(), travel.dx.abs()),
      };
      return along >= panHysteresis && along > across;
    }

    var output = before;
    for (final interaction in _held.keys.toList()) {
      if (!_held.containsKey(interaction) ||
          !interaction.dragAxes.any(dragsAlong)) {
        continue;
      }
      _held.remove(interaction);
      output = _apply(
        output,
        interaction,
        interaction.handle(down.continued(time: move.time)),
      );
    }
    return output;
  }

  SessionOutput _deliver(SessionOutput before, InteractionInput input) {
    var output = before;
    for (final interaction in _accepting) {
      if (!_held.containsKey(interaction) &&
          !_cancelled.contains(interaction)) {
        output = _apply(output, interaction, interaction.handle(input));
      }
    }
    return output;
  }

  SessionOutput _apply(
    SessionOutput output,
    Interaction interaction,
    InteractionUpdate update,
  ) {
    if (interaction.role == InteractionRole.observer) {
      if (update.events.isEmpty) return output;
      return SessionOutput(
        disposition: output.disposition,
        events: [...output.events, ...update.events],
      );
    }
    final holds = switch (interaction.role) {
      InteractionRole.gesture => true,
      InteractionRole.control =>
        !(_down?.contested ?? false) || update.recognizes,
      InteractionRole.content || InteractionRole.observer => false,
    };
    final claim = holds && update.claims && !_claimed;
    if (claim) _claimed = true;
    if (update.recognizes) _recognized(interaction);
    final reject =
        update.fails &&
        _failed.add(interaction) &&
        !_claimed &&
        _failed.length == _accepting.length;
    final disposition = switch ((claim, reject)) {
      (true, _) => GestureDisposition.accepted,
      (_, true) => GestureDisposition.rejected,
      _ => null,
    };
    if (disposition == null && update.events.isEmpty) return output;
    return SessionOutput(
      disposition: output.disposition ?? disposition,
      events: [...output.events, ...update.events],
    );
  }

  void _recognized(Interaction winner) {
    final pointer = _down?.pointer;
    for (final other in _accepting) {
      if (identical(other, winner) || !_cancelled.add(other)) continue;
      if (_held.remove(other) != null || pointer == null) continue;
      other.handle(
        PointerCancelInput(
          time: _time,
          pointer: pointer,
          reason: PointerCancelReason.taken,
        ),
      );
    }
  }

  void _end() {
    _down = null;
    _latest = null;
    _held.clear();
  }
}

/// How an input host hands a session its touches, in two halves.
///
/// The pointer line (`PointerLine`) hands each event to the observers
/// ([observe]) as it reaches the region, as a `Listener` hears it, for as
/// long as [observes] the pointer; and to the others ([track]) where the
/// gesture arena's members hear it, while the region contends for the
/// touch. When another gesture takes the touch it tells the others
/// ([lost]) and keeps handing the observers the pointer until it lifts:
///
/// ```text
///            down     lost        up
/// track      +--------+                   arena members
/// observes   +--------------------+       observers of that pointer
/// ```
@internal
extension InteractionSessionInternal on InteractionSession {
  /// Whether an observer hears [pointer]: one accepted its down and it has
  /// not lifted or been cancelled.
  bool observes(int pointer) => _observing.containsKey(pointer);

  /// Answers a stamped pointer input for the observers only: what an input
  /// host hands on as the event reaches the region, as a `Listener` hears
  /// it, before the gesture arena's members hear it ([track]).
  SessionOutput observe(InteractionInput input) {
    final List<Interaction>? observers;
    switch (input) {
      case PointerDownInput(:final pointer):
        observers = [
          for (final observer in _observers)
            if (observer.accepts(input)) observer,
        ];
        if (observers.isEmpty) return SessionOutput.none;
        _observing[pointer] = observers;
      case PointerMoveInput(:final pointer):
        observers = _observing[pointer];
      case PointerUpInput(:final pointer) || PointerCancelInput(:final pointer):
        observers = _observing.remove(pointer);
      default:
        return SessionOutput.none;
    }
    if (observers == null) return SessionOutput.none;
    final events = <InteractionEvent>[
      for (final observer in observers) ...observer.handle(input).events,
    ];
    return events.isEmpty ? SessionOutput.none : SessionOutput(events: events);
  }

  /// Answers a stamped input for every interaction but the observers: what
  /// an input host hands on where the gesture arena's members hear the
  /// event.
  SessionOutput track(InteractionInput input) {
    _time = input.time;
    switch (input) {
      case PointerDownInput():
        if (_down != null) {
          return const SessionOutput(disposition: GestureDisposition.rejected);
        }
        _accepting.clear();
        _failed.clear();
        _cancelled.clear();
        _held.clear();
        _claimed = false;
        for (final interaction in interactions) {
          if (interaction.role != InteractionRole.observer &&
              interaction.accepts(input)) {
            _accepting.add(interaction);
          }
        }
        if (_accepting.isEmpty) {
          return const SessionOutput(disposition: GestureDisposition.rejected);
        }
        _down = input;
        _latest = null;
        var output = SessionOutput.none;
        for (final interaction in _accepting) {
          final at = _deliveryTime(interaction, input);
          if (at > input.time) {
            _held[interaction] = at;
          } else {
            output = _apply(output, interaction, interaction.handle(input));
          }
        }
        return output;
      case PointerMoveInput():
        if (_down?.pointer != input.pointer) return SessionOutput.none;
        _latest = input;
        return _deliver(_dragging(advance(input.time), input), input);
      case PointerUpInput():
        final down = _down;
        if (down == null || down.pointer != input.pointer) {
          return SessionOutput.none;
        }
        var output = advance(input.time);
        for (final interaction in _held.keys.toList()) {
          _held.remove(interaction);
          output = _apply(
            output,
            interaction,
            interaction.handle(down.continued(time: input.time)),
          );
        }
        for (final interaction in _accepting) {
          if (_cancelled.contains(interaction)) continue;
          output = _apply(output, interaction, interaction.handle(input));
        }
        _end();
        return output;
      case PointerAcceptedInput():
        if (_down?.pointer != input.pointer) return SessionOutput.none;
        return _deliver(SessionOutput.none, input);
      case PointerCancelInput():
        final down = _down;
        if (down == null || down.pointer != input.pointer) {
          return SessionOutput.none;
        }
        final output = _deliver(SessionOutput.none, input);
        _end();
        return output;
      default:
        var output = SessionOutput.none;
        for (final interaction in interactions) {
          output = _apply(output, interaction, interaction.handle(input));
        }
        return output;
    }
  }

  /// The touch of [pointer] went to another gesture at [time], or the region
  /// gave it up: held deliveries are dropped and delivered interactions
  /// cancelled.
  ///
  /// Observers keep hearing it.
  SessionOutput lost(double time, int pointer) => track(
    PointerCancelInput(
      time: time,
      pointer: pointer,
      reason: PointerCancelReason.taken,
    ),
  );
}
