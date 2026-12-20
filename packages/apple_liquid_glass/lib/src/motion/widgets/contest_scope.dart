import 'package:apple_liquid_glass/motion/input.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Marks the input hosts below a host whose interactions contend with the
/// controls inside it ([Interaction.contendsWithControls]): their touches
/// start [PointerDownInput.contested].
@internal
final class const ContestScope({
  /// Whether a host around contends with the controls below.
  required final bool contested,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Marks [child] as [contested] or not.
  this;

  /// Whether a host around [context] contends with the controls below it;
  /// [listen] makes [context] depend on it.
  static bool of(BuildContext context, {bool listen = true}) =>
      (listen
              ? context.dependOnInheritedWidgetOfExactType<ContestScope>()
              : context.getInheritedWidgetOfExactType<ContestScope>())
          ?.contested ??
      false;

  @override
  bool updateShouldNotify(ContestScope oldWidget) =>
      contested != oldWidget.contested;
}
