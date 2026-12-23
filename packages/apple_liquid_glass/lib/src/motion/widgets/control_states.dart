import 'package:apple_liquid_glass/src/motion/widgets/input_target.dart';
import 'package:apple_liquid_glass/src/motion/widgets/wasted_frames.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The states a control shows: what it says of itself ([declared]), disabled
/// when it is not [enabled], and while it is, the [inputStates] its input
/// keeps.
///
/// A disabled control shows none of them but focus under directional
/// navigation (a TV remote), whose focus can rest on it.
@internal
Set<WidgetState> shownStates({
  required Set<WidgetState> declared,
  required bool enabled,
  required Set<WidgetState> inputStates,
  bool? isFocused,
  NavigationMode? navigation,
}) {
  assert(
    declared.every(
      (s) => s != WidgetState.disabled && !InputTarget.inputOwned.contains(s),
    ),
    'A control declares neither disabled (controlled by enabled) nor an '
    'input-owned state: $declared',
  );
  final focused = isFocused ?? inputStates.contains(WidgetState.focused);
  return {
    ...declared,
    if (!enabled) WidgetState.disabled,
    if (enabled)
      for (final state in inputStates)
        if (state != WidgetState.focused) state,
    if (focused && (enabled || navigation == NavigationMode.directional))
      WidgetState.focused,
  };
}

/// [current] with the states a control's region writes replaced by [shown].
///
/// The region owns disabled, the input states and what it showed [before],
/// such as a state its control no longer declares; a state another writer
/// put there, such as an app's selected or error, stays.
@internal
Set<WidgetState> replaceShown(
  Set<WidgetState> current, {
  required Set<WidgetState> before,
  required Set<WidgetState> shown,
}) => {
  for (final state in current)
    if (state != WidgetState.disabled &&
        !InputTarget.inputOwned.contains(state) &&
        !before.contains(state))
      state,
  ...shown,
};

/// Holds a control's [WidgetState] set in one [WidgetStatesController]: the
/// one the control's widget gives ([statesController]) or one of the state's
/// own.
///
/// The control's `InputRegion` writes the control's states there: the control
/// says its facts to the region (`enabled`, `states`, `isFocused`) and builds
/// its look as the region's child through [withStates], which reads them. A
/// state an app keeps on a controller it gives (selected, error) stays.
///
/// See also:
///
///  * `InputRegion`, which writes the states.
///  * `InputZonesController`, which holds the states of zones.
///  * `ControlledValue`, for a control whose parent owns the value.
mixin ControlStates<T extends StatefulWidget> on State<T> {
  WidgetStatesController? _own;

  /// The controller supplied by the widget, or null to allocate an internal
  /// one.
  WidgetStatesController? get statesController;

  /// The resolved [WidgetStatesController] for this control.
  WidgetStatesController get widgetStates =>
      statesController ?? (_own ??= WidgetStatesController());

  /// Builds the control's look with its states, as a child of the
  /// `InputRegion` that writes them: its first build and each change show
  /// what the region wrote, and a change rebuilds only the look.
  @protected
  Widget withStates(
    Widget Function(BuildContext context, Set<WidgetState> states) builder,
  ) => ValueListenableBuilder(
    valueListenable: widgetStates,
    builder: (context, states, _) => builder(context, {...states}),
  );

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(() {
      DebugRebuilds.built(this);
      return true;
    }(), 'counts what a change builds in debug only');
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }
}
