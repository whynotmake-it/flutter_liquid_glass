import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_values.dart';
import 'package:flutter/foundation.dart';

/// Something an interaction did at a modelled time, which a control may
/// answer with a haptic.
///
/// An app's interaction raises events of its own by extending this class;
/// they reach the host's `feedback` as the ones below do. The haptic an
/// event is answered with plays only for an event a pointer raised
/// ([source]): a key or an assistive action is answered without one, as
/// UIKit's controls are.
///
/// See also:
///
///  * [InteractionUpdate], which carries the events of one input.
///  * `MotionHaptic`, a haptic a control may answer an event with.
@immutable
abstract base class const InteractionEvent({
  /// The motion time of the event.
  required final double time,

  /// Where the input that raised the event came from, a timed reaction's
  /// event included: the input that started it.
  required final InputSource source,
}) {
  /// Creates an event at [time] raised by an input from [source].
  this;
}

/// The region was activated: a tap, a click or an activation input.
///
/// See also:
///
///  * `PressInteraction`, which raises one on a release inside.
///  * `CommandInteraction`, which raises one for a key or an assistive action.
final class const ActivationEvent({
  required super.time,
  required super.source,
}) extends InteractionEvent {
  /// Creates an activation event.
  this;
}

/// A long press with an arming stage armed: a release from now on
/// recognizes it (`LongPressInteraction.armAfter`).
///
/// See also:
///
///  * `LongPressInteraction.armAfter`, the stage it reports.
///  * [LongPressStartEvent], the recognition.
final class const LongPressArmEvent({required super.time})
    extends InteractionEvent {
  /// Creates an arming event; only a touch arms.
  this : super(source: InputSource.pointer);
}

/// A long press was recognized.
///
/// See also:
///
///  * `LongPressInteraction`, which raises it.
///  * [LongPressArmEvent], the arming before it.
final class const LongPressStartEvent({
  required super.time,
  required super.source,
}) extends InteractionEvent {
  /// Creates a long press event.
  this;
}

/// A finger that slides across the targets of a control moved onto
/// another one: what `InputZones(slides:)` reports to its feedback for each
/// zone the finger slides onto, never for the one it lands on.
///
/// See also:
///
///  * `InputZones.slides`, where a finger slides across zones.
///  * [InteractionEvent], the family it belongs to.
final class const ScrubChangeEvent({required super.time})
    extends InteractionEvent {
  /// Creates the event; only a finger slides.
  this : super(source: InputSource.pointer);
}

/// How far an interaction has taken a touch, each one holding what the
/// one before it holds.
enum InteractionVerdict() {
  /// It has not taken the touch.
  none,

  /// It holds the touch against other gestures, as a tap waiting for its
  /// second tap does.
  claimed,

  /// It recognized its gesture: it holds the touch, and the others in its
  /// region stop hearing it.
  recognized,
}

/// What an interaction made of an input.
///
/// See also:
///
///  * [InteractionEvent], the events it carries.
///  * `SessionOutput`, what a session makes of the updates.
@immutable
final class const InteractionUpdate({
  /// How far the interaction has taken the touch.
  final InteractionVerdict verdict = InteractionVerdict.none,

  /// Whether the interaction gave up the touch.
  final bool fails = false,

  /// What it did, for haptics.
  final List<InteractionEvent> events = const [],
}) {
  /// Describes an update.
  this;

  /// The answer to an activation: an [ActivationEvent] at [input]'s time and
  /// from its source, with [verdict].
  InteractionUpdate.activated(
    InteractionInput input, {
    InteractionVerdict verdict = InteractionVerdict.none,
  }) : this(
         verdict: verdict,
         events: [ActivationEvent(time: input.time, source: input.source)],
       );

  /// Nothing happened.
  static const InteractionUpdate none = InteractionUpdate();

  /// Whether the interaction holds the touch against other gestures.
  bool get claims => verdict != InteractionVerdict.none;

  /// Whether the interaction recognized its gesture.
  bool get recognizes => verdict == InteractionVerdict.recognized;

  /// This update and then [other], as one answer: the further of the two
  /// verdicts, a failure when either fails, and the events of both in order.
  ///
  /// An interaction with stages, or one made of others, answers an input
  /// with the updates of its stages this way.
  InteractionUpdate then(InteractionUpdate other) {
    if (identical(other, none)) return this;
    if (identical(this, none)) return other;
    return InteractionUpdate(
      verdict: verdict.index >= other.verdict.index ? verdict : other.verdict,
      fails: fails || other.fails,
      events: [...events, ...other.events],
    );
  }
}
