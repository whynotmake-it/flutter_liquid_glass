import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/src/foundation/menu_metrics.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_placed.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_specs.dart';
import 'package:flutter/foundation.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassMenuMetrics;

/// The laid out content of one menu card: its height, what it draws and
/// where it reacts to touches.
///
/// See also:
///
///  * [GlassMenuMetrics], the sizes it is laid out with.
///  * [MenuSpec], what [MenuLayout.build] lays out.
///  * [MenuTarget] and [MenuPlaced], its touch places and elements.
@immutable
class const MenuLayout({
  /// The height of the content.
  required final double height,

  /// The width of the content.
  required final double width,

  /// The places that react to touches.
  final List<MenuTarget> targets = const [],

  /// What the content draws.
  final List<MenuPlaced> elements = const [],

  /// Whether a deferred group is still loading.
  final bool loading = false,
}) {
  /// Creates a layout.
  this;

  /// [rows] rows of [rowHeight] between [inset]s, reversed when
  /// [reversed]: target `i` is row `i`.
  ///
  /// [width], [rowHeight] and [inset] default to [GlassMenuMetrics.width],
  /// [GlassMenuMetrics.rowHeight] and [GlassMenuMetrics.topInset] of
  /// [GlassMenuMetrics.standard].
  factory MenuLayout.uniform(
    int rows, {
    double? width,
    double? rowHeight,
    double? inset,
    bool reversed = false,
  }) {
    const m = GlassMenuMetrics.standard;
    final w = width ?? m.width;
    final row = rowHeight ?? m.rowHeight;
    final pad = inset ?? m.topInset;
    return MenuLayout(
      height: 2 * pad + row * rows,
      width: w,
      targets: [
        for (var i = 0; i < rows; i++)
          MenuTarget(
            rect: Rect.fromLTWH(
              0,
              pad + row * (reversed ? rows - 1 - i : i),
              w,
              row,
            ),
          ),
      ],
    );
  }

  /// Lays out [specs] as the iOS 27 menu does.
  ///
  /// [header] makes it a submenu card under that submenu's header. The
  /// entries outside sections are full-width rows; a section carries its
  /// own size and selection. [widgetHeight] answers the
  /// height of a free-form row (keyed by its key or its place);
  /// [titleLines] answers how many lines a title takes when it may wrap to
  /// more than one. [reversed] reverses the groups and the rows inside
  /// them, for a menu opening upward; a right-to-left [textDirection] mirrors
  /// the frames.
  factory MenuLayout.build(
    List<MenuSpec> specs, {
    GlassMenuMetrics metrics = GlassMenuMetrics.standard,
    bool reversed = false,
    TextDirection textDirection = TextDirection.ltr,
    MenuRowSpec? header,
    double? Function(Object key)? widgetHeight,
    int Function(
      String text,
      double width,
      int maxLines, {
      required bool subtitle,
    })?
    titleLines,
  }) {
    final groups = <_Group>[];
    var loading = false;
    _Group? open;
    var widgetIndex = 0;
    void flush() {
      final group = open;
      if (group != null && group.items.isNotEmpty) groups.add(group);
      open = null;
    }

    void add(
      List<MenuSpec> list,
      MenuSpecSize kind,
      int maxLines, {
      required bool section,
    }) {
      for (final spec in list) {
        switch (spec) {
          case MenuRowSpec():
            (open ??= _Group(kind, maxLines)).items.add(spec);
          case MenuWidgetSpec():
            (open ??= _Group(
              kind,
              maxLines,
            )).items.add(_WidgetSlot(spec, spec.key ?? widgetIndex));
            widgetIndex++;
          case MenuDividerSpec():
            if (!section) flush();
          case MenuLoadingSpec():
            loading = true;
            (open ??= _Group(kind, maxLines)).items.add(spec);
          case MenuSectionSpec():
            flush();
            open = _Group(
              spec.size,
              spec.maxTitleLines ?? metrics.titleLines,
              header: spec.title,
              singleSelection: spec.singleSelection,
            );
            add(
              spec.children,
              spec.size,
              spec.maxTitleLines ?? metrics.titleLines,
              section: true,
            );
            flush();
        }
      }
    }

    add(specs, MenuSpecSize.rows, metrics.titleLines, section: false);
    flush();
    if (reversed) {
      groups.setAll(0, groups.reversed.toList());
      for (final group in groups) {
        if (group.kind == MenuSpecSize.rows) {
          group.items.setAll(0, group.items.reversed.toList());
        }
      }
    }

    var selection = false;
    for (final group in groups) {
      if (group.singleSelection) selection = true;
      if (group.kind != MenuSpecSize.rows) continue;
      for (final item in group.items) {
        if (item is MenuRowSpec && item.marked) selection = true;
      }
    }
    bool imagesOf(_Group group) => group.items.any(
      (Object item) => switch (item) {
        MenuRowSpec(:final hasIcon) => hasIcon,
        MenuLoadingSpec() => true,
        _ => false,
      },
    );
    final m = metrics;
    final width = m.width;
    final check = selection ? m.selectionCheckCenter : null;
    final headerStart = selection ? m.selectionHeaderStart : m.headerStart;

    final elements = <MenuPlaced>[];
    final targets = <MenuTarget>[];
    Rect mirror(Rect r) => textDirection == TextDirection.rtl
        ? Rect.fromLTRB(width - r.right, r.top, width - r.left, r.bottom)
        : r;
    void place(
      MenuPlaced Function(int target) element, {
      required Rect rect,
      MenuTargetKind? kind,
      bool keepsOpen = false,
      Object? entry,
    }) {
      final index = elements.length;
      var target = -1;
      if (kind != null) {
        target = targets.length;
        targets.add(
          MenuTarget(
            rect: mirror(rect),
            kind: kind,
            keepsOpen: keepsOpen,
            entry: entry,
            element: index,
          ),
        );
      }
      elements.add(element(target));
    }

    void placeCell(MenuRowSpec spec, Rect rect, MenuPlacedKind kind) => place(
      (int target) => MenuPlaced(
        kind: kind,
        rect: mirror(rect),
        entry: spec.entry,
        target: target,
      ),
      kind: _targetKind(spec),
      keepsOpen: spec.keepsOpen,
      entry: spec.entry,
      rect: rect,
    );

    var y = 0.0;

    // A list row at y, its height returned.
    double placeRow(
      MenuRowSpec item, {
      required double? image,
      required double titleStart,
      required int maxLines,
    }) {
      int linesOf(String text, {required bool subtitle}) =>
          item.submenu || maxLines <= 1 || titleLines == null
          ? 1
          : math.min(
              maxLines,
              titleLines(
                text,
                m.titleEnd - titleStart,
                maxLines,
                subtitle: subtitle,
              ),
            );
      final lines = linesOf(item.title, subtitle: false);
      final subtitle = item.subtitle;
      final subtitleLines = subtitle == null
          ? 1
          : linesOf(subtitle, subtitle: true);
      final height =
          (subtitle == null ? m.rowHeight : m.subtitleRowHeight) +
          (lines - 1) * m.extraLineHeight +
          (subtitleLines - 1) * m.extraSubtitleLineHeight;
      final rect = Rect.fromLTWH(0, y, width, height);
      place(
        (int target) => MenuPlaced(
          kind: MenuPlacedKind.row,
          rect: mirror(rect),
          entry: item.entry,
          checkCenter: check,
          imageCenter: image,
          titleStart: titleStart,
          titleEnd: m.titleEnd,
          maxLines: item.submenu ? 1 : maxLines,
          target: target,
        ),
        kind: _targetKind(item),
        keepsOpen: item.keepsOpen,
        entry: item.entry,
        rect: rect,
      );
      return height;
    }

    if (header != null) {
      final rect = Rect.fromLTWH(0, 0, width, m.cardHeaderHeight);
      place(
        (int target) => MenuPlaced(
          kind: MenuPlacedKind.cardHeader,
          rect: mirror(rect),
          entry: header.entry,
          title: header.title,
          imageCenter: header.hasIcon ? m.imageCenter : null,
          titleStart: header.hasIcon ? m.titleStart : m.plainTitleStart,
          titleEnd: m.titleEnd,
          target: target,
        ),
        kind: MenuTargetKind.back,
        entry: header.entry,
        rect: rect,
      );
      y = m.cardHeaderHeight;
    }
    MenuSpecSize? previous;
    var endsWithCells = false;
    for (final group in groups) {
      final cellGroup =
          group.kind == MenuSpecSize.small || group.kind == MenuSpecSize.medium;
      endsWithCells = cellGroup;
      if (previous == null) {
        // Cells start at the list's top (menu passport).
        if (group.header == null && !cellGroup) y += m.topInset;
      } else {
        // The upper group's bottom inset, the hairline, the lower group's
        // top inset; cells and a section header take none.
        final below = previous == MenuSpecSize.rows ? m.sectionInset : 0.0;
        final above =
            cellGroup ||
                group.header != null ||
                group.kind == MenuSpecSize.palette
            ? 0.0
            : m.sectionInset;
        final gap = switch (previous) {
          MenuSpecSize.palette => 0.0,
          _ when group.kind == MenuSpecSize.palette =>
            2 * below + m.separatorHeight,
          _ => below + m.separatorHeight + above,
        };
        if (previous != MenuSpecSize.palette) {
          final line = y + below + m.separatorHeight / 2;
          elements.add(
            MenuPlaced(
              kind: MenuPlacedKind.separator,
              rect: Rect.fromLTRB(
                m.separatorInset,
                line - 0.5,
                width - m.separatorInset,
                line + 0.5,
              ),
            ),
          );
        }
        y += gap;
      }
      final title = group.header;
      if (title != null) {
        elements.add(
          MenuPlaced(
            kind: MenuPlacedKind.header,
            rect: mirror(Rect.fromLTWH(0, y, width, m.headerHeight)),
            title: title,
            titleStart: headerStart,
            titleEnd: m.titleEnd,
          ),
        );
        y += group.kind == MenuSpecSize.rows
            ? m.rowsAfterHeader
            : m.cellsAfterHeader;
      }
      switch (group.kind) {
        case MenuSpecSize.rows:
          final images = imagesOf(group);
          final image = images
              ? (selection ? m.selectionImageCenter : m.imageCenter)
              : null;
          final titleStart = switch ((selection, images)) {
            (true, true) => m.selectionTitleStart,
            (false, true) => m.titleStart,
            (true, false) => m.selectionOnlyTitleStart,
            (false, false) => m.plainTitleStart,
          };
          for (final item in group.items) {
            switch (item) {
              case MenuRowSpec():
                y += placeRow(
                  item,
                  image: image,
                  titleStart: titleStart,
                  maxLines: group.maxLines,
                );
              case _WidgetSlot(:final spec, :final key):
                final height =
                    spec.height ?? widgetHeight?.call(key) ?? m.rowHeight;
                elements.add(
                  MenuPlaced(
                    kind: MenuPlacedKind.widget,
                    rect: mirror(Rect.fromLTWH(0, y, width, height)),
                    entry: spec.entry,
                    titleStart: m.widgetInset,
                    titleEnd: width - m.widgetInset,
                    key: key,
                  ),
                );
                y += height;
              case MenuLoadingSpec(:final title):
                elements.add(
                  MenuPlaced(
                    kind: MenuPlacedKind.loading,
                    rect: mirror(Rect.fromLTWH(0, y, width, m.rowHeight)),
                    title: title,
                    checkCenter: check,
                    imageCenter: image ?? m.imageCenter,
                    titleStart: images ? titleStart : m.titleStart,
                    titleEnd: m.titleEnd,
                  ),
                );
                y += m.rowHeight;
            }
          }
        case MenuSpecSize.palette:
          final cells = group.items.whereType<MenuRowSpec>().toList();
          final n = math.max(1, cells.length);
          final cell = math.min(
            m.paletteMaxCellWidth,
            m.paletteCellWidth * 5 / n,
          );
          var x = (width - cell * n) / 2;
          for (final entry in cells) {
            final rect = Rect.fromLTWH(x, y, cell, m.paletteCellHeight);
            placeCell(entry, rect, MenuPlacedKind.palette);
            x += cell;
          }
          y += m.paletteCellHeight;
        case MenuSpecSize.small || MenuSpecSize.medium:
          final small = group.kind == MenuSpecSize.small;
          final perRow = small ? m.smallPerRow : m.mediumPerRow;
          final height = small ? m.smallCellHeight : m.mediumCellHeight;
          final all = group.items.whereType<MenuRowSpec>().toList();
          // Only the group's first row is cells; every element past it is
          // an ordinary row under them, as UIKit lays them out (4 medium
          // elements: 3 cells and a row; 5 small: 4 cells and a row).
          final cells = all.take(perRow).toList();
          final rows = all.skip(perRow).toList();
          // Fewer cells than a row share it, each the floor of its share to
          // a third of a point, the middle cell of an odd count or the last
          // of an even one taking what is left: 4 small cells of 234 are
          // 58.33, 58.33, 58.33 and 59.
          final room = width - 2 * m.cellInset;
          final share = (room / cells.length * 3).floorToDouble() / 3;
          final wide = cells.length.isOdd
              ? cells.length ~/ 2
              : cells.length - 1;
          var x = m.cellInset;
          for (var i = 0; i < cells.length; i++) {
            final w = i == wide ? room - share * (cells.length - 1) : share;
            placeCell(
              cells[i],
              Rect.fromLTWH(x, y, w, height),
              small ? MenuPlacedKind.small : MenuPlacedKind.medium,
            );
            x += w;
          }
          if (cells.isNotEmpty) y += height;
          for (final row in rows) {
            endsWithCells = false;
            y += placeRow(
              row,
              image: row.hasIcon ? m.imageCenter : null,
              titleStart: row.hasIcon ? m.titleStart : m.plainTitleStart,
              maxLines: 1,
            );
          }
      }
      previous = cellGroup && !endsWithCells ? MenuSpecSize.rows : group.kind;
    }
    y += groups.isEmpty && header == null
        ? m.topInset
        : endsWithCells
        ? 0
        : m.bottomInset;
    return MenuLayout(
      height: y,
      width: width,
      targets: targets,
      elements: elements,
      loading: loading,
    );
  }

  /// The index of the target at [position] in content coordinates, or
  /// null.
  int? targetAt(Offset position) {
    for (var i = 0; i < targets.length; i++) {
      if (targets[i].rect.contains(position)) return i;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is MenuLayout &&
      other.height == height &&
      other.width == width &&
      listEquals(other.targets, targets) &&
      listEquals(other.elements, elements) &&
      other.loading == loading;

  @override
  int get hashCode => Object.hash(
    height,
    width,
    Object.hashAll(targets),
    Object.hashAll(elements),
    loading,
  );

  @override
  String toString() =>
      'MenuLayout(height: $height, width: $width, targets: $targets, '
      'elements: $elements, loading: $loading)';
}

MenuTargetKind? _targetKind(MenuRowSpec spec) => !spec.enabled
    ? null
    : spec.submenu
    ? MenuTargetKind.submenu
    : MenuTargetKind.action;

class _Group(
  final MenuSpecSize kind,
  final int maxLines, {
  final String? header,
  final bool singleSelection = false,
}) {
  final List<Object> items = [];
}

class const _WidgetSlot(final MenuWidgetSpec spec, final Object key) {}
