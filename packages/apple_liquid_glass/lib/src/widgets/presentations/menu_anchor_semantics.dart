import 'dart:ui' as ui;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Merges the control into one node that is expanded while the menu shows,
/// as large as the anchor's minimum target; the long press that opens the
/// menu merges in from the hold of the anchor's region below.
///
/// The node reads the message of a tooltip around the control as its own,
/// so a tooltip names the control, not a node above it.
@internal
class const MenuControlSemantics({
  required final bool expanded,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<MenuControlSemantics> createState() => _MenuControlSemanticsState();
}

class _MenuControlSemanticsState()
    extends State<MenuControlSemantics>
    with RawTooltipClaim<MenuControlSemantics> {
  @override
  Widget build(BuildContext context) => _ControlSemantics(
    expanded: widget.expanded,
    tooltip: tooltip,
    child: widget.child,
  );
}

class const _ControlSemantics({
  required final bool expanded,
  required final String? tooltip,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderControlSemantics createRenderObject(BuildContext context) =>
      _RenderControlSemantics(expanded: expanded, tooltip: tooltip);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderControlSemantics renderObject,
  ) {
    renderObject
      ..expanded = expanded
      ..tooltip = tooltip;
  }
}

class _RenderControlSemantics({
  required var bool _expanded,
  required var String? _tooltip,
}) extends RenderProxyBox {
  bool get expanded => _expanded;
  set expanded(bool value) {
    if (value == _expanded) return;
    _expanded = value;
    markNeedsSemanticsUpdate();
  }

  String? get tooltip => _tooltip;
  set tooltip(String? value) {
    if (value == _tooltip) return;
    _tooltip = value;
    markNeedsSemanticsUpdate();
  }

  @override
  Rect get semanticBounds => glassButtonReach.hitRect(Offset.zero & size);

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isSemanticBoundary = true;
    config.isMergingSemanticsOfDescendants = true;
    config.isExpanded = _expanded;
    final tooltip = _tooltip;
    if (tooltip != null) config.tooltip = tooltip;
  }
}

/// What a screen reader hears of [element], one description whether the
/// row is a target the menu's layer describes or a row that describes
/// itself (a disabled one, a header, a loading row).
///
/// An item, an option or a submenu is a button labeled by its title, valued
/// by its subtitle, and enabled as its entry is. One whose state is not off
/// is a `menuItemCheckbox`, enabled or not: on a row, checked when on and
/// mixed when mixed, as its mark draws; a cell draws no mark and reads
/// checked and selected while its state is not off, not selected while off.
/// A submenu is collapsed on its row or cell and expanded on the header of
/// its card, the back target. A section's header is a header and a loading
/// row a live region; a divider and a free-form row say nothing.
@internal
SemanticsProperties menuRowSemantics(MenuPlaced element) =>
    switch (element.kind) {
      MenuPlacedKind.header => SemanticsProperties(
        header: true,
        label: element.title,
      ),
      MenuPlacedKind.loading => SemanticsProperties(
        label: element.title,
        liveRegion: true,
      ),
      MenuPlacedKind.separator ||
      MenuPlacedKind.widget => const SemanticsProperties(),
      MenuPlacedKind.row ||
      MenuPlacedKind.palette ||
      MenuPlacedKind.small ||
      MenuPlacedKind.medium ||
      MenuPlacedKind.cardHeader => _entrySemantics(element),
    };

SemanticsProperties _entrySemantics(MenuPlaced element) {
  final entry = element.entry;
  final kind = element.kind;
  final (String label, String? value, bool enabled) = switch (entry) {
    GlassMenuItem(:final title, :final subtitle, :final enabled) ||
    GlassSubmenu(:final title, :final subtitle, :final enabled) => (
      title,
      subtitle,
      enabled,
    ),
    _ => (element.title ?? '', null, true),
  };
  final state = entry is GlassMenuItem ? entry.state : GlassMenuItemState.off;
  final checkable = state != GlassMenuItemState.off;
  final row = kind == MenuPlacedKind.row;
  final cell = !row && kind != MenuPlacedKind.cardHeader;
  return SemanticsProperties(
    label: label,
    value: value,
    button: true,
    enabled: enabled,
    role: checkable
        ? ui.SemanticsRole.menuItemCheckbox
        : ui.SemanticsRole.menuItem,
    checked: checkable ? !row || state == GlassMenuItemState.on : null,
    mixed: row && state == GlassMenuItemState.mixed ? true : null,
    selected: cell ? checkable : null,
    expanded: entry is GlassSubmenu ? kind == MenuPlacedKind.cardHeader : null,
  );
}

/// The custom actions a screen reader offers for [entries] without opening
/// their menu, as UIKit's `accessibilityCustomActions` give a context menu's
/// actions, in the menu's order.
///
/// Each enabled, shown [GlassMenuItem] with an action runs it; each enabled
/// [GlassPopUpItem] reports its value through [selection], and none is
/// offered without one. Sections give their entries; an enabled, shown
/// submenu gives its own, each labeled by
/// [GlassLocalizations.menuItemInSubmenuLabel] with the submenu's title
/// first. What a [GlassMenuDeferred] loads is not offered: listing it would
/// load it before the menu opens.
@internal
Map<CustomSemanticsAction, VoidCallback> menuActions(
  List<GlassMenuEntry> entries, {
  required GlassLocalizations localizations,
  GlassMenuSelection? selection,
}) => _actions(
  entries,
  localizations,
  selection?.onChanged,
  (title) => title,
);

Map<CustomSemanticsAction, VoidCallback> _actions(
  List<GlassMenuEntry> entries,
  GlassLocalizations localizations,
  ValueChanged<Object?>? report,
  String Function(String title) label,
) => {
  for (final entry in entries)
    ...switch (entry) {
      GlassMenuItem(
        :final title,
        :final onPressed?,
        enabled: true,
        hidden: false,
      ) =>
        {CustomSemanticsAction(label: label(title)): onPressed},
      GlassPopUpItem<Object?>(:final title, :final value, enabled: true)
          when report != null =>
        {CustomSemanticsAction(label: label(title)): () => report(value)},
      GlassMenuSection(:final children) => _actions(
        children,
        localizations,
        report,
        label,
      ),
      GlassSubmenu(
        :final title,
        :final children,
        enabled: true,
        hidden: false,
      ) =>
        _actions(
          children,
          localizations,
          report,
          (item) => label(localizations.menuItemInSubmenuLabel(title, item)),
        ),
      _ => const <CustomSemanticsAction, VoidCallback>{},
    },
};
