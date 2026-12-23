import 'dart:ui';

import 'package:apple_liquid_glass/src/motion_laws/menu_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_specs.dart';
import 'package:meta/meta.dart';

/// What choosing a [MenuTarget] does.
enum MenuTargetKind() {
  /// Runs an item's action.
  action,

  /// Opens a submenu card.
  submenu,

  /// Closes the top submenu card.
  back,
}

/// A place in a menu that reacts to a touch.
///
/// See also:
///
///  * [MenuPlaced], an element the menu draws.
@immutable
class const MenuTarget({
  /// The frame, in the coordinates of its card's content.
  required final Rect rect,

  /// What choosing the target does.
  final MenuTargetKind kind = MenuTargetKind.action,

  /// Whether the menu stays open after the target's action.
  final bool keepsOpen = false,

  /// The entry behind the target ([MenuSpec.entry]).
  final Object? entry,

  /// The index of the element the target belongs to in
  /// [MenuLayout.elements], or -1.
  final int element = -1,
}) {
  /// Creates a target.
  this;

  @override
  bool operator ==(Object other) =>
      other is MenuTarget &&
      other.rect == rect &&
      other.kind == kind &&
      other.keepsOpen == keepsOpen &&
      other.entry == entry &&
      other.element == element;

  @override
  int get hashCode => Object.hash(rect, kind, keepsOpen, entry, element);

  @override
  String toString() =>
      'MenuTarget(rect: $rect, kind: ${kind.name}, keepsOpen: $keepsOpen, '
      'entry: $entry, element: $element)';
}

/// The kind of a [MenuPlaced] element.
enum MenuPlacedKind() {
  /// A full-width row of an item or a submenu.
  row,

  /// A section header.
  header,

  /// The hairline between two groups.
  separator,

  /// A palette cell.
  palette,

  /// A small cell.
  small,

  /// A medium cell.
  medium,

  /// The row shown while a deferred group loads.
  loading,

  /// A free-form row.
  widget,

  /// The header of a submenu card.
  cardHeader,
}

/// One element of a laid out menu.
///
/// See also:
///
///  * [MenuTarget], where the element reacts to a touch.
@immutable
class const MenuPlaced({
  /// The kind of the element.
  required final MenuPlacedKind kind,

  /// The frame, in the coordinates of its card's content.
  required final Rect rect,

  /// The entry drawn ([MenuSpec.entry]), if any.
  final Object? entry,

  /// The text of a header or a loading row.
  final String? title,

  /// The center of the selection mark from the leading edge, when the
  /// menu has a selection column.
  final double? checkCenter,

  /// The center of the glyph from the leading edge, when the menu has a
  /// glyph column.
  final double? imageCenter,

  /// The start of the title from the leading edge.
  final double titleStart = 0,

  /// The end of the title from the leading edge.
  final double titleEnd = 0,

  /// The most lines the title wraps to.
  final int maxLines = 1,

  /// The index of the element's target in [MenuLayout.targets], or -1.
  final int target = -1,

  /// The identity of a free-form row's measured height.
  final Object? key,
}) {
  /// Creates an element.
  this;

  @override
  bool operator ==(Object other) =>
      other is MenuPlaced &&
      other.kind == kind &&
      other.rect == rect &&
      other.entry == entry &&
      other.title == title &&
      other.checkCenter == checkCenter &&
      other.imageCenter == imageCenter &&
      other.titleStart == titleStart &&
      other.titleEnd == titleEnd &&
      other.maxLines == maxLines &&
      other.target == target &&
      other.key == key;

  @override
  int get hashCode => Object.hash(
    kind,
    rect,
    entry,
    title,
    checkCenter,
    imageCenter,
    titleStart,
    titleEnd,
    maxLines,
    target,
    key,
  );

  @override
  String toString() =>
      'MenuPlaced(kind: ${kind.name}, rect: $rect, entry: $entry, '
      'title: $title, checkCenter: $checkCenter, imageCenter: $imageCenter, '
      'titleStart: $titleStart, titleEnd: $titleEnd, maxLines: $maxLines, '
      'target: $target, key: $key)';
}
