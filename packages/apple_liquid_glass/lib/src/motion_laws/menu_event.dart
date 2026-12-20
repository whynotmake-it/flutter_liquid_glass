import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_placed.dart';

/// What a [MenuMotion] tells its host, at the motion [time] it
/// happened.
///
/// See also:
///
///  * `MenuMotion.drainEvents`, which hands them out.
sealed class const MenuEvent(
  /// The motion time of the reaction that raised the event, in seconds.
  final double time,
) {}

/// The highlighted target changed from [from] to [to] (null for none).
final class const MenuHighlightChanged(
  super.time,

  /// The target highlighted before, or null.
  final MenuTarget? from,

  /// The target highlighted now, or null.
  final MenuTarget? to,
) extends MenuEvent {
  /// Creates the event.
  this;
}

/// The action of [target] runs, before the menu starts closing.
final class const MenuActivated(
  super.time,

  /// The target whose action runs.
  final MenuTarget target, {

  /// The card [target] is on, 0 for the root list.
  required final int card,

  /// The index of [target] on its card.
  required final int index,
}) extends MenuEvent {
  /// Creates the event.
  this;
}
