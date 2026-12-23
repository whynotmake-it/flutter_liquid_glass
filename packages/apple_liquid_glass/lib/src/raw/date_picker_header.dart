import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// One part of a date picker's header, the month title or an arrow: a
/// button of its own for input, focus and accessibility, with a target of
/// 44 points.
class const DatePickerHeaderPart({
  /// Where the part's region writes its states.
  required final WidgetStatesController states,

  /// The part's interactions.
  required final List<Interaction> interactions,

  /// Whether the part takes input.
  required final bool enabled,

  /// What accessibility reads for the part.
  required final String label,

  /// The part's look; accessibility reads [label] in its place.
  required final Widget child,

  /// What accessibility reads as the part's value, or null.
  final String? value,

  /// Whether accessibility announces a change of [value].
  final bool liveRegion = false,

  /// The part's focus node, or null for its own.
  final FocusNode? focusNode,
  super.key,
}) extends StatelessWidget {
  /// Creates a header part whose [interactions] answer input on [child].
  this;

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: interactions,
    enabled: enabled,
    statesController: states,
    focusNode: focusNode,
    semantics: SemanticsProperties(
      label: label,
      button: true,
      value: value,
      liveRegion: liveRegion,
    ),
    reach: glassTargetReach,
    child: ExcludeSemantics(child: child),
  );
}
