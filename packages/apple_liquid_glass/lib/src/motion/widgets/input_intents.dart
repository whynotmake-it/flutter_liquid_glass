import 'package:apple_liquid_glass/motion/input.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/input.dart' show ValueCommand;

/// Asks the focused control for its context menu, through
/// [defaultShortcuts] or an app's own keys.
///
/// UIKit: the context menu a hardware keyboard opens on the focused view.
/// Flutter: none; the keys reach no widget by default.
///
/// An `InputRegion` or an `InputZones` zone whose interaction
/// takes [InputKind.contextMenu] (a `SecondaryClickInteraction`) binds
/// [defaultShortcuts] around its focus and turns the intent into a
/// [ContextMenuInput] at its centre, where a menu anchors. The focused,
/// innermost host that has a context menu handles it: unlike activation,
/// a host's menu also opens from a focused part inside it that has no menu
/// of its own, such as a row under a context menu. An app replaces what it
/// does with an `Actions` above the host or binds more keys to it with a
/// `Shortcuts` above the host.
///
/// See also:
///
///  * [AdjustValueIntent], the intent that steps a value.
///  * `ContextMenuInput`, what a host turns it into.
///  * `SecondaryClickInteraction`, which answers it.
class const ContextMenuIntent() extends Intent {
  /// Asks for the context menu.
  this;

  /// The keys a host binds: the context menu key and Shift+F10, as on
  /// Windows and Linux desktops.
  static const Map<ShortcutActivator, Intent> defaultShortcuts = {
    SingleActivator(LogicalKeyboardKey.contextMenu): ContextMenuIntent(),
    SingleActivator(LogicalKeyboardKey.f10, shift: true): ContextMenuIntent(),
  };
}

/// Asks the focused region to step its value, through [defaultShortcuts]
/// or an app's own keys, on a slider, a stepper or a page control.
///
/// Flutter: the private adjustment intent of `Slider`.
///
/// An `InputRegion` whose interaction takes [InputKind.adjustment] binds
/// [defaultShortcuts] around its focus, as `Slider` does inside its own
/// widget, and turns the intent into an [AdjustInput]. An app replaces
/// what a command does with an `Actions` above the region (the region's
/// action is `Action.overridable`), and binds more keys to the intent with
/// a `Shortcuts` above the region; the keys the region binds itself come
/// first, as `Slider`'s do.
///
/// See also:
///
///  * [ContextMenuIntent], the intent that asks for a menu.
///  * [AdjustInput], what a region turns it into.
///  * `ValueCommand`, the steps there are.
class const AdjustValueIntent(
  /// The step asked for.
  final ValueCommand command,
) extends Intent {
  /// Asks for [command].
  this;

  static const Map<ShortcutActivator, Intent> _vertical = {
    SingleActivator(LogicalKeyboardKey.arrowUp): AdjustValueIntent(
      ValueCommand.increase,
    ),
    SingleActivator(LogicalKeyboardKey.arrowDown): AdjustValueIntent(
      ValueCommand.decrease,
    ),
    SingleActivator(LogicalKeyboardKey.home): AdjustValueIntent(
      ValueCommand.toMinimum,
    ),
    SingleActivator(LogicalKeyboardKey.end): AdjustValueIntent(
      ValueCommand.toMaximum,
    ),
    SingleActivator(LogicalKeyboardKey.pageUp): AdjustValueIntent(
      ValueCommand.increaseLarge,
    ),
    SingleActivator(LogicalKeyboardKey.pageDown): AdjustValueIntent(
      ValueCommand.decreaseLarge,
    ),
  };

  static const Map<ShortcutActivator, Intent> _downward = {
    SingleActivator(LogicalKeyboardKey.arrowDown): AdjustValueIntent(
      ValueCommand.increase,
    ),
    SingleActivator(LogicalKeyboardKey.arrowUp): AdjustValueIntent(
      ValueCommand.decrease,
    ),
    SingleActivator(LogicalKeyboardKey.home): AdjustValueIntent(
      ValueCommand.toMinimum,
    ),
    SingleActivator(LogicalKeyboardKey.end): AdjustValueIntent(
      ValueCommand.toMaximum,
    ),
    SingleActivator(LogicalKeyboardKey.pageDown): AdjustValueIntent(
      ValueCommand.increaseLarge,
    ),
    SingleActivator(LogicalKeyboardKey.pageUp): AdjustValueIntent(
      ValueCommand.decreaseLarge,
    ),
  };

  static const Map<ShortcutActivator, Intent> _leftToRight = {
    SingleActivator(LogicalKeyboardKey.arrowRight): AdjustValueIntent(
      ValueCommand.increase,
    ),
    SingleActivator(LogicalKeyboardKey.arrowLeft): AdjustValueIntent(
      ValueCommand.decrease,
    ),
  };

  static const Map<ShortcutActivator, Intent> _rightToLeft = {
    SingleActivator(LogicalKeyboardKey.arrowLeft): AdjustValueIntent(
      ValueCommand.increase,
    ),
    SingleActivator(LogicalKeyboardKey.arrowRight): AdjustValueIntent(
      ValueCommand.decrease,
    ),
  };

  static const Map<ShortcutActivator, Intent> _traditionalLeftToRight = {
    ..._leftToRight,
    ..._vertical,
  };

  static const Map<ShortcutActivator, Intent> _traditionalRightToLeft = {
    ..._rightToLeft,
    ..._vertical,
  };

  static const Map<ShortcutActivator, Intent> _downwardLeftToRight = {
    ..._leftToRight,
    ..._downward,
  };

  static const Map<ShortcutActivator, Intent> _downwardRightToLeft = {
    ..._rightToLeft,
    ..._downward,
  };

  /// The keys a value region binds in [direction] under [navigation]: the arrow
  /// toward the end of the line increases (right in left-to-right, left in
  /// right-to-left), the other decreases, and in traditional navigation the
  /// arrow toward where the value [grows] increases (up by default, as a
  /// slider's; down for a list, whose next row lies below), the other
  /// decreases, Home and End go to the minimum and maximum, and Page Up and
  /// Page Down take a larger step the same ways.
  ///
  /// In directional navigation (a TV remote) only the horizontal arrows are
  /// bound, so up and down still move focus.
  static Map<ShortcutActivator, Intent> defaultShortcuts(
    TextDirection direction,
    NavigationMode navigation, {
    VerticalDirection grows = VerticalDirection.up,
  }) => switch ((navigation, direction, grows)) {
    (NavigationMode.directional, TextDirection.ltr, _) => _leftToRight,
    (NavigationMode.directional, TextDirection.rtl, _) => _rightToLeft,
    (NavigationMode.traditional, TextDirection.ltr, VerticalDirection.up) =>
      _traditionalLeftToRight,
    (NavigationMode.traditional, TextDirection.rtl, VerticalDirection.up) =>
      _traditionalRightToLeft,
    (NavigationMode.traditional, TextDirection.ltr, VerticalDirection.down) =>
      _downwardLeftToRight,
    (NavigationMode.traditional, TextDirection.rtl, VerticalDirection.down) =>
      _downwardRightToLeft,
  };
}

/// Which ways an adjustable value can move now: a value at its maximum
/// cannot increase, one at its minimum cannot decrease.
///
/// UIKit: none; a control leaves `accessibilityIncrement` without effect
/// at its end. Flutter: `SemanticsProperties.onIncrease` left null at the
/// maximum, as `Slider` does.
///
/// An input host offers only the value commands it [allows]: the
/// accessibility increase and decrease, and the keys of
/// [AdjustValueIntent]; a key it does not take reaches what lies around
/// the host, as when nothing adjusts.
///
/// See also:
///
///  * [AdjustInput], a step asked of the value.
///  * [ValueCommand], the steps there are.
@immutable
final class AdjustRange {
  /// A value that can [canIncrease] and [canDecrease].
  const AdjustRange({this.canIncrease = true, this.canDecrease = true});

  /// The room of [value] between [min] and [max].
  const AdjustRange.of(
    double value, {
    required double min,
    required double max,
  }) : canIncrease = value < max,
       canDecrease = value > min;

  /// A value with room both ways: what a host assumes when it is given no
  /// range.
  static const AdjustRange open = AdjustRange();

  /// Whether the value can go up.
  final bool canIncrease;

  /// Whether the value can go down.
  final bool canDecrease;

  /// Whether [command] can move the value now.
  bool allows(ValueCommand command) => switch (command) {
    .increase || .increaseLarge || .toMaximum => canIncrease,
    .decrease || .decreaseLarge || .toMinimum => canDecrease,
  };

  @override
  bool operator ==(Object other) =>
      other is AdjustRange &&
      other.canIncrease == canIncrease &&
      other.canDecrease == canDecrease;

  @override
  int get hashCode => Object.hash(canIncrease, canDecrease);

  @override
  String toString() =>
      'AdjustRange(canIncrease: $canIncrease, canDecrease: $canDecrease)';
}
