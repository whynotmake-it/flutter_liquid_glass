import 'package:apple_liquid_glass/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// The colors of a widget in [states]: a style's [WidgetStateProperty]
/// resolved in the states, then, when it gives a [GlassDynamicColor], at
/// [context].
@internal
final class const StateColors(
  /// Where dynamic colors resolve.
  final BuildContext context,

  /// The widget's states.
  final Set<WidgetState> states,
) {
  /// The colors of the widget at [context] in [states].
  this;

  /// [property] in [states], or [fallback] where it gives no color.
  Color call(WidgetStateProperty<Color?>? property, [Color? fallback]) =>
      GlassDynamicColor.resolve(
        (property?.resolve(states) ?? fallback)!,
        context,
      );

  /// [property] in [states], or null where it gives no color.
  Color? maybe(WidgetStateProperty<Color?>? property) =>
      GlassDynamicColor.maybeResolve(property?.resolve(states), context);
}

/// [child] at half opacity while [states] hold [WidgetState.disabled], as a
/// disabled switch, slider or segmented control draws.
///
/// Measured on an iPhone 16 Pro (switch passport, "Disabled").
@internal
Widget dimmedWhenDisabled(Set<WidgetState> states, Widget child) => Opacity(
  opacity: states.contains(WidgetState.disabled) ? 0.5 : 1,
  child: child,
);
