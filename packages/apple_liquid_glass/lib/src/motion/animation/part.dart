import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/traits.dart';
import 'package:meta/meta.dart';

/// Checks, in debug builds, each change of a motion part before its owner
/// hears it, and throws to refuse one.
///
/// The motion render objects set it once one follows motion
/// (`RenderMotionFollowMixin`): it refuses a change made while a render
/// object paints, since paint reads motion and never moves it.
@internal
void Function(MotionPart part)? debugCheckMotionChange;

/// Something a `Motion` owns and moves on its time cursor: a value moving to
/// a target, keyframes, a signal, a rect, a loop or a smaller motion.
///
/// Rest is a property of the part's course, not a change: [restTime] says
/// from when nothing visible moves, and [restFrom] declares it, so a
/// command stamped before that time still starts from the course at its own
/// time.
///
/// See also:
///
///  * [Motion], which owns parts.
///  * `MotionValue`, a value that moves to its target.
///  * `MotionLoop`, a part that steps frames.
abstract base class MotionPart() {
  /// Creates a part no motion owns yet.
  this;

  Motion? _owner;

  /// Tells the owning motion that the part changed, so its root wakes on
  /// the clock; a part calls it after every command that moves it.
  @protected
  void changed() {
    assert(() {
      debugCheckMotionChange?.call(this);
      return true;
    }(), 'checks a change in debug only');
    _owner?.partChanged();
  }

  /// The parts this part is made of, which share its owner and so its
  /// clock and traits: a rect's center, width and height.
  @protected
  Iterable<MotionPart> get subparts => const [];

  /// The clock of the owning motion, else [MotionClock.instance]: a part's
  /// clock when it was given none.
  @protected
  MotionClock get ownerClock => _owner?.clock ?? MotionClock.instance;

  /// The motion preferences of the owning motion, else
  /// [MotionTraits.platform]: a part no motion owns follows the platform, and
  /// one that should follow an app's override is owned by a `Motion` under a
  /// `MotionScope`.
  @protected
  MotionTraits get ownerTraits => _owner?.traits ?? MotionTraits.platform();

  /// The earliest time from which every component stays within [tolerance] of
  /// where it comes to rest, or null while a change of the part's own is
  /// pending ([dueAfter]).
  ///
  /// A null [tolerance] is the part's own rest.
  double? restTime([double? tolerance]);

  /// Whether nothing visible moves at [t] until [dueAfter]: the part is
  /// within [tolerance] now, though a pending change of its own may move it
  /// later.
  bool restsAt(double t, [double? tolerance]);

  /// Declares the part at rest from [t], which is no earlier than [restTime]:
  /// reads at or after [t] answer where it comes to rest, with no velocity.
  ///
  /// The course is kept, so a later command stamped before [t] starts from the
  /// course at its own time; the declaration only rounds what is drawn, by less
  /// than the part's rest.
  void restFrom(double t);

  /// The time of the part's next change of its own after [t] (a delayed
  /// retarget, a curve that starts later, a keyframe's next step), or null.
  double? dueAfter(double t);

  /// Whether the part is settled at [t]: it rests and nothing of its own is
  /// due after.
  @nonVirtual
  bool settledAt(double t) => restsAt(t) && dueAfter(t) == null;

  /// When a clock that has shown the part at [t] has something new to show, so
  /// it can sleep until then; null when that is the next frame, or when nothing
  /// of the part's own is due.
  ///
  /// A part that rests waits for its next change ([dueAfter]). One that moves
  /// so slowly that a frame shows nothing new, such as a `MotionValue` on a
  /// linear curve of minutes, answers when it has moved as far as shows.
  double? wakeAt(double t) => restsAt(t) ? dueAfter(t) : null;
}

/// Internal ownership link for [MotionPart] within the package.
@internal
extension MotionPartInternal on MotionPart {
  Motion? get owner => _owner;
  set owner(Motion? value) {
    _owner = value;
    for (final part in subparts) {
      part.owner = value;
    }
  }
}
