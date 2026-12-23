import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether [node] is an entry of a menu, as a screen reader hears one.
bool isGlassMenuItem(SemanticsNode node) => const {
  SemanticsRole.menuItem,
  SemanticsRole.menuItemCheckbox,
  SemanticsRole.menuItemRadio,
}.contains(node.role);

String? _readingOf(GlassTabDestination destination) =>
    destination.semanticLabel ?? glassLabelTextOf(destination.label);

bool _isTabOf(GlassTabDestination destination, Object tab) =>
    destination.id == tab || _readingOf(destination) == tab;

bool _isTab(Element element, Object tab) {
  final widget = element.widget;
  if (widget is GlassTabSidebarRow) {
    return _isTabOf(widget.details.destination, tab);
  }
  final bar = element.findAncestorWidgetOfExactType<GlassTabBar>();
  if (bar == null) return false;
  for (final destination in bar.destinations) {
    if (!_isTabOf(destination, tab)) continue;
    if (identical(destination.label, widget)) return true;
    // A prominent tab's circle draws its glyph alone, read as the tab.
    if (destination.prominent &&
        element is RenderObjectElement &&
        element.renderObject.debugSemantics?.label == _readingOf(destination)) {
      return true;
    }
  }
  return false;
}

/// Finders for the widgets of `apple_liquid_glass`.
extension GlassFinders on CommonFinders {
  /// Finds the item of a navigation bar or toolbar whose `GlassBarItem.key`
  /// is [key], as the bar draws it.
  Finder glassBarItem(LocalKey key, {bool skipOffstage = true}) =>
      byWidgetPredicate(
        (widget) => debugIsGlassBarItem(widget, key),
        description: 'the bar item $key',
        skipOffstage: skipOffstage,
      );

  /// Finds the tab of [tab] where it shows: the title a tab bar draws for
  /// it, the circle of a prominent tab, or its row in a tab sidebar, a
  /// `GlassTabSidebarRow`.
  ///
  /// [tab] is a `GlassTabDestination.id` (`GlassTab.id`), or what the tab
  /// reads: its `semanticLabel`, or the text of its label. Unlike
  /// `find.text`, it does not find the same title elsewhere, such as the
  /// navigation bar of the tab's page. A sidebar's rows of an app's own
  /// `rowBuilder` are not found. An id equal to another tab's reading finds
  /// both tabs.
  Finder glassTab(Object tab, {bool skipOffstage = true}) => byElementPredicate(
    (element) => _isTab(element, tab),
    description: 'the tab $tab',
    skipOffstage: skipOffstage,
  );

  /// Finds the button that shows or hides a sidebar: the tab sidebar's of a
  /// `GlassTabScaffold` or a `GlassTabSidebar`, or the list column's of a
  /// `GlassSplitView`.
  ///
  /// It finds the button by what a screen reader reads for it, Show Sidebar
  /// or Hide Sidebar in the app's `GlassLocalizations`, so like
  /// `find.bySemanticsLabel` it needs semantics on
  /// (`tester.ensureSemantics()`) and finds a button only while it is in the
  /// semantics tree. Where several shells show one, scope it:
  /// `find.descendant(of: shell, matching: find.glassSidebarButton())`.
  Finder glassSidebarButton({bool skipOffstage = true}) {
    if (!SemanticsBinding.instance.semanticsEnabled) {
      throw StateError(
        'Semantics are not enabled: call tester.ensureSemantics() before '
        'find.glassSidebarButton, and dispose its handle after.',
      );
    }
    return byElementPredicate(
      (element) {
        if (element is! RenderObjectElement) return false;
        final label = element.renderObject.debugSemantics?.label;
        if (label == null || label.isEmpty) return false;
        final strings = GlassLocalizations.of(element);
        return label == strings.showSidebarLabel ||
            label == strings.hideSidebarLabel;
      },
      description: 'the sidebar button',
      skipOffstage: skipOffstage,
    );
  }

  /// Finds the list row of [row]: its id (its section's, else its own
  /// `GlassListRow.id`), or the text of its title (of its child for a row
  /// without one). An id equal to another row's title finds both rows.
  Finder glassListRow(Object row, {bool skipOffstage = true}) =>
      byElementPredicate(
        (element) => switch (element.widget) {
          final GlassListRow widget =>
            (RawGlassList.maybeIdOf(element) ?? widget.id) == row ||
                glassLabelTextOf(widget.title ?? widget.child) == row,
          _ => false,
        },
        description: 'the list row $row',
        skipOffstage: skipOffstage,
      );
}

/// Finders for what the widgets of `apple_liquid_glass` read to assistive
/// technology, for what is not one widget of its own.
extension GlassSemanticsFinders on CommonSemanticsFinders {
  /// Finds the entry titled [title] of a menu on screen, a `GlassMenuItem`
  /// or a `GlassSubmenu`, as a screen reader hears it: a menu item.
  ///
  /// Unlike `find.text`, it does not find the anchor, the page or a context
  /// menu's preview that show the same title. A menu's entries are drawn
  /// together and read one by one, so it finds them in the semantics tree:
  /// `tester.semantics.tap` acts on one, and the actions of `GlassTester`
  /// tap where one shows.
  FinderBase<SemanticsNode> glassMenuItem(String title, {FlutterView? view}) =>
      byPredicate(
        (node) => isGlassMenuItem(node) && node.label == title,
        describeMatch: (plurality) => switch (plurality) {
          Plurality.one => 'the menu entry $title',
          Plurality.zero || Plurality.many => 'menu entries $title',
        },
        view: view,
      );
}
