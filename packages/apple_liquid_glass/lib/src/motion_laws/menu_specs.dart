import 'package:meta/meta.dart';

/// How the elements of a group of a menu are laid out.
enum MenuSpecSize() {
  /// Full-width rows.
  rows,

  /// Small cells, four to a row.
  small,

  /// Medium cells, three to a row.
  medium,

  /// One row of palette cells.
  palette,
}

/// What the layout of a menu reads of one of its entries: its kind, its
/// size and whether it has an icon, with no widget.
///
/// The presenter builds the specs from its entries and keeps each entry in
/// [entry], which the layout hands back on the elements and targets it
/// places for it without reading it.
///
/// See also:
///
///  * `MenuLayout.build`, which lays the specs out.
///  * `GlassMenuEntry`, the widgets' entries the specs describe.
@immutable
sealed class const MenuSpec({
  /// The presenter's entry behind the spec, opaque to the layout.
  final Object? entry,
}) {}

/// An item or a submenu: a row, or a cell in a group of cells.
final class const MenuRowSpec({
  /// The title, measured when it may wrap.
  required final String title,

  /// The line under the title, or null; a row with one is taller.
  final String? subtitle,

  /// Whether the row shows an icon, which opens the icon column.
  final bool hasIcon = false,

  /// Whether choosing the row does anything; a disabled row is no target.
  final bool enabled = true,

  /// Whether the menu stays open after the row's action.
  final bool keepsOpen = false,

  /// Whether the row shows a selection mark, which opens the selection
  /// column.
  final bool marked = false,

  /// Whether the row opens a submenu card.
  final bool submenu = false,
  super.entry,
}) extends MenuSpec {
  /// Describes a row titled [title].
  this;
}

/// A free-form row of the presenter's own.
final class const MenuWidgetSpec({
  /// The row's height, or null for its measured one.
  final double? height,

  /// The identity of the row's measured height, or null for its place
  /// among the free-form rows.
  final Object? key,
  super.entry,
}) extends MenuSpec {
  /// Describes a free-form row [height] high, or as high as measured under
  /// [key] when null.
  this;
}

/// The line between two groups of a list.
final class const MenuDividerSpec({super.entry}) extends MenuSpec {
  /// Describes a divider.
  this;
}

/// A row that stands for a group still loading.
final class const MenuLoadingSpec(
  /// The row's title.
  final String title, {
  super.entry,
}) extends MenuSpec {
  /// Describes a loading row titled [title].
  this;
}

/// A group of its own, with an optional header.
final class const MenuSectionSpec({
  /// The section's entries.
  required final List<MenuSpec> children,

  /// The header, or null for none.
  final String? title,

  /// Whether the section is a single choice, which opens the selection
  /// column.
  final bool singleSelection = false,

  /// How the section's entries are laid out.
  final MenuSpecSize size = MenuSpecSize.rows,

  /// The most lines a row title wraps to, or null for one.
  final int? maxTitleLines,
  super.entry,
}) extends MenuSpec {
  /// Describes a section of [children].
  this;
}
