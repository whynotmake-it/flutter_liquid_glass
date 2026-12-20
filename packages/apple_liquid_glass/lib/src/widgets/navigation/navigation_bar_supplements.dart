import 'package:apple_liquid_glass/src/widgets/controls/search_field.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_entry.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// An item a container adds at an end of the navigation bar of the first
/// page of its content, the page with no glass page below it, such as a
/// split view's sidebar button in its primary column; it stands in a
/// capsule of its own, at the end, beside the page's own items. An item
/// [beforeBack] stands on every page's bar.
@internal
class const GlassBarSupplement({
  required super.child,

  /// The item at the leading end, or null for none.
  final GlassBarItem? leading,

  /// The item at the trailing end, or null for none.
  final GlassBarItem? trailing,

  /// Goes back from the first page of [child], which gets a back button
  /// for it, such as a tab scaffold pushed as a page gives the first pages
  /// of its tabs; null for none.
  final VoidCallback? back,

  /// The item at the leading end of every page's bar, before its back
  /// button or its own leading items, as UIKit's split view keeps its
  /// sidebar button there at every depth of the secondary column while the
  /// primary column is hidden (split view passport); null for none.
  final GlassBarItem? beforeBack,
  super.key,
}) extends InheritedWidget {
  /// Adds [leading] and [trailing] to the bar of the first page of [child],
  /// and [beforeBack] to the bar of every page of it.
  this;

  /// The supplement around [context], or null for none.
  static GlassBarSupplement? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassBarSupplement>();

  @override
  bool updateShouldNotify(GlassBarSupplement oldWidget) =>
      leading != oldWidget.leading ||
      trailing != oldWidget.trailing ||
      back != oldWidget.back ||
      beforeBack != oldWidget.beforeBack;
}

/// A search field a container gives the pages of [child]: a tab scaffold's
/// search page beside its tab sidebar, where UIKit's search tab leaves the
/// field to the page's navigation bar (search tab bar passport, iPad).
/// A page's [GlassNavigationBar] with no field of its own stacks it. The
/// container keeps the supplement in place with a null [field] where its
/// own bar holds the field, so its pages keep their state.
@internal
class const GlassSearchSupplement({
  /// The field, usually a [GlassSearchField], or null for none.
  required final Widget? field,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Gives [field] to the pages of [child].
  this;

  /// The field around [context], or null for none.
  static Widget? fieldOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<GlassSearchSupplement>()
      ?.field;

  @override
  bool updateShouldNotify(GlassSearchSupplement oldWidget) =>
      field != oldWidget.field;
}
