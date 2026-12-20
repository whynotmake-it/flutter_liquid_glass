part of 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold.dart';

// The focus scope of a tab or of the search. Tab goes on from its last
// control to the sidebar and the bars, as it does from a nested route's.
// A navigator asks its scope for the focus as it adds a page, whatever
// holds it: while a control outside the scope holds it, such as a sidebar
// row the keyboard selects tabs with, the tab built for it leaves it there.
class _TabFocus(String debugLabel) extends FocusScopeNode {
  this
    : super(
        debugLabel: debugLabel,
        traversalEdgeBehavior: TraversalEdgeBehavior.parentScope,
      );

  @override
  void requestFocus([FocusNode? node]) {
    final held = FocusManager.instance.primaryFocus;
    if (node == null &&
        held != null &&
        held is! FocusScopeNode &&
        !held.ancestors.contains(this)) {
      return;
    }
    super.requestFocus(node);
  }

  void take() => super.requestFocus();
}

// Selects a tab for [GlassSelectTabIntent] while it can be selected.
class _SelectTab(final _GlassTabScaffoldState _state)
    extends Action<GlassSelectTabIntent> {
  @override
  bool isEnabled(GlassSelectTabIntent intent) =>
      _state._tabFor(intent)?.enabled ?? false;

  @override
  void invoke(GlassSelectTabIntent intent) {
    if (_state._tabFor(intent) case final tab?) _state._show(tab.id);
  }
}

/// Selects a tab of the closest [GlassTabScaffold], as a tap on its bar or
/// its sidebar row does, but a selected tab stays as it is: the tab [tab],
/// or with [GlassSelectTabIntent.at] the tab at a position.
///
/// UIKit: none; an app binds command-1 to command-9 itself. Flutter: an
/// [Intent] that [Shortcuts] map keys to.
///
/// The scaffold selects only a tab it has and that is enabled, and closes
/// its search first.
///
/// See also:
///
///  * [GlassToggleSidebarIntent], which shows and hides the sidebar.
///  * [GlassTabController], which holds the selected tab.
class const GlassSelectTabIntent._({
  /// The id of the tab to select ([GlassTab.id]), or null for the tab at
  /// [position].
  final String? tab,

  /// The position of the tab to select in [GlassTabScaffold.tabs], or null
  /// for the tab [tab].
  final int? position,
}) extends Intent {
  /// Creates the intent of selecting the tab [tab].
  const GlassSelectTabIntent(String tab) : this._(tab: tab);

  /// Creates the intent of selecting the tab at [position] of the
  /// scaffold's tabs, as the number keys do.
  const GlassSelectTabIntent.at(int position) : this._(position: position);

  /// The number keys to the first nine tabs as an app on [platform] binds
  /// them, for [GlassTabScaffold.shortcuts]: command-1 to command-9 on iOS
  /// and macOS, control-1 to control-9 elsewhere, as browsers bind their
  /// tabs on Windows and Linux.
  ///
  /// Flutter: as `DefaultTextEditingShortcuts` binds its keys by
  /// [defaultTargetPlatform].
  static Map<ShortcutActivator, Intent> numberShortcutsFor(
    TargetPlatform platform,
  ) => switch (platform) {
    TargetPlatform.iOS || TargetPlatform.macOS => _commandNumbers,
    _ => _controlNumbers,
  };

  static final _commandNumbers = _numbers(command: true);
  static final _controlNumbers = _numbers(command: false);

  static Map<ShortcutActivator, Intent> _numbers({required bool command}) => {
    for (final (i, key) in const [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ].indexed)
      SingleActivator(key, meta: command, control: !command):
          GlassSelectTabIntent.at(i),
  };
}
