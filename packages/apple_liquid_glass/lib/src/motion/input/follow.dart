import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';

/// What follows one touch as it goes: a press body, a lens, a slider's knob, a
/// menu's card.
///
/// It decides nothing about the touch; the region's other interactions do.
///
/// See also:
///
///  * [FollowInteraction], which feeds it from a region.
///  * [Interaction], for input that decides about a touch.
abstract class PointerFollower() {
  /// Creates a pointer follower.
  this;

  /// A finger touched at [input]'s position.
  void down(PointerDownInput input);

  /// The finger moved.
  void move(PointerMoveInput input);

  /// The finger lifted.
  void up(PointerUpInput input);

  /// The touch ended without a release.
  void cancel(PointerCancelInput input);

  /// The mouse moved over the region, or left it.
  void hover(PointerHoverInput input) {}
}

/// Feeds one pointer at a time to [follower], and the hover, as they come; it
/// claims nothing.
///
/// Once another interaction of the region recognizes the touch, [follower]
/// hears a cancel, unless this one's role is `InteractionRole.observer`.
///
/// A gesture by default, so it hears the touch at contact even inside a
/// scroll view, which holds back only the region's press: a glass button
/// lifts at once there, as UIKit's does.
///
/// See also:
///
///  * [PointerFollower], what it feeds.
///  * `DragInteraction`, which claims the touch once it travels.
final class FollowInteraction(
  /// What hears the touch.
  final PointerFollower follower, {
  super.role,
}) extends Interaction {
  /// Creates an interaction that feeds [follower].
  this;

  int? _pointer;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when _pointer == null && accepts(input):
        _pointer = input.pointer;
        follower.down(input);
      case PointerMoveInput() when input.pointer == _pointer:
        follower.move(input);
      case PointerUpInput() when input.pointer == _pointer:
        _pointer = null;
        follower.up(input);
      case PointerCancelInput() when input.pointer == _pointer:
        _pointer = null;
        follower.cancel(input);
      case PointerHoverInput():
        follower.hover(input);
      default:
    }
    return InteractionUpdate.none;
  }
}
