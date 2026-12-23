import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:flutter/foundation.dart';

/// An interaction that the keyboard and accessibility reach and no touch
/// does: Space, Enter and the accessibility tap call [onActivate], the
/// value keys and the accessibility increase and decrease call [onAdjust],
/// the accessibility dismiss calls [onDismiss].
///
/// UIKit: an accessibility element's `accessibilityActivate`,
/// `accessibilityIncrement` and `accessibilityPerformEscape`. Flutter: the
/// actions of a `Shortcuts` and `Actions` pair.
///
/// It takes no [InputKind.pointer]: a region that holds only such
/// interactions is not hit, so a touch reaches what lies under it, and a
/// zone's touches stay with what holds the zone. An activation answers
/// with an [ActivationEvent], as a press does.
///
/// See also:
///
///  * `PressInteraction`, which answers touches as well as keys.
///  * [ActivateInput], the command that reaches its activation.
///  * [AdjustInput], the command that reaches its value steps.
final class CommandInteraction({
  super.role,

  /// Called with each activation.
  final ValueChanged<ActivateInput>? onActivate,

  /// Called with each value command.
  final ValueChanged<AdjustInput>? onAdjust,

  /// Called with each dismissal: what a toast or a banner that a swipe
  /// dismisses offers instead of the swipe.
  final ValueChanged<DismissInput>? onDismiss,
}) extends Interaction {
  /// Creates an interaction for [onActivate], [onAdjust], [onDismiss] or
  /// any of them together.
  this
    : assert(
        onActivate != null || onAdjust != null || onDismiss != null,
        'A CommandInteraction answers an activation, a value command, a '
        'dismissal or several of them.',
      ),
      takes = {
        if (onActivate != null) InputKind.activation,
        if (onAdjust != null) InputKind.adjustment,
        if (onDismiss != null) InputKind.dismiss,
      };

  @override
  final Set<InputKind> takes;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case ActivateInput() when onActivate != null:
        onActivate!(input);
        return InteractionUpdate.activated(input);
      case AdjustInput() when onAdjust != null:
        onAdjust!(input);
      case DismissInput() when onDismiss != null:
        onDismiss!(input);
      default:
    }
    return InteractionUpdate.none;
  }
}
