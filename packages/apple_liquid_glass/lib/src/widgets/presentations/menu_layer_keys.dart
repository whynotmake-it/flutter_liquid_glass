import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_semantics.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_scope.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_scroll.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_zone_ids.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The keyboard and focus of an open menu's top card: its rows as zones,
/// the focus that highlights a row, choosing and going back, and the row
/// the focus moves to when a key changes the card.
@internal
class MenuLayerKeys(
  final MenuLayerScope _layer, {

  /// The zones of the top card's rows.
  required final InputZonesController<int> zones,

  /// The ids of those zones.
  required final MenuZoneIds ids,

  /// The root list's scrolling, which reveals the focused row.
  required final MenuLayerScroll scroll,
}) {
  /// Creates the keys of the layer it is given, whose top card's rows are
  /// the zones of [zones] under [ids].
  this;

  // The row of the next top card the keyboard moves to: -1 for its first
  // row, else a target index; null when no key changed the card.
  int? _pending;
  int? _lastFocused;
  String _typed = '';
  double? _typedAt;

  /// A letter typed while the menu has the keyboard moves the focus to the next
  /// enabled row whose title starts with what was typed within the last second,
  /// as UIKit's type select does (`allowsTypeSelect`): one letter again steps
  /// on to the next such row, more letters narrow the match from the focused
  /// row.
  ///
  /// Called by the zones for a printable key that no `Shortcuts` binds.
  bool typeSelect(int zone, String character, double time) {
    if (!_layer.current) return false;
    final last = _typedAt;
    final fresh = last == null || time - last > 1;
    _typed = (fresh ? '' : _typed) + character.toLowerCase();
    _typedAt = time;
    final targets = _layer.motion.cards[_layer.built.top].layout.targets;
    final count = targets.length;
    if (count == 0) return true;
    final from = ids.targetOf(zone);
    final again = _typed.length > 1 && _typed.split('').toSet().length == 1;
    final prefix = again ? _typed.substring(0, 1) : _typed;
    final start = _typed.length == 1 || again ? from + 1 : math.max(from, 0);
    for (var step = 0; step < count; step++) {
      final index = (start + step) % count;
      final title = switch (targets[index].entry) {
        GlassMenuItem(:final title, enabled: true) => title,
        GlassSubmenu(:final title, enabled: true) => title,
        _ => null,
      };
      if (title != null && title.toLowerCase().startsWith(prefix)) {
        zones.requestFocus(ids.idOf(index));
        break;
      }
    }
    return true;
  }

  /// The top card is now [top]: the focus a key asked for moves onto its
  /// row, carried by the zone that has the focus.
  void cardChanged(int top) {
    final pending = _pending;
    _pending = null;
    final focused = zones.focusedZone;
    ids.clear();
    if (pending == null || focused == null) return;
    final targets = _layer.motion.cards[top].layout.targets;
    var target = pending;
    if (pending < 0) {
      target = targets.indexWhere(
        (MenuTarget t) => t.kind != MenuTargetKind.back,
      );
      if (target < 0) target = 0;
    }
    if (target >= targets.length || target == focused) return;
    ids.swap(focused, target);
  }

  /// Chooses [index] of the top card at [at], now when null; [pending] is
  /// where the focus moves when that changes the card, or null to leave it.
  void choose(int index, {int? pending, double? at}) {
    if (!_layer.current) return;
    final built = _layer.built;
    final target = built.targetAt(index);
    if (target == null) return;
    _pending = switch (target.kind) {
      MenuTargetKind.submenu => pending,
      MenuTargetKind.back =>
        pending == null ? null : _layer.motion.cards[built.top].source,
      MenuTargetKind.action => null,
    };
    _layer.command((motion, t) => motion.select(t, index), at: at);
  }

  /// Sends the top submenu card back; with [keys] the focus moves to the
  /// row it grew out of.
  void back({required bool keys}) {
    final top = _layer.built.top;
    if (!_layer.current || top == 0) return;
    if (keys) _pending = _layer.motion.cards[top].source;
    _layer.command((motion, t) => motion.back(t));
  }

  /// The focus moved among the zones: the motion highlights the focused
  /// row, which the root list reveals.
  void focusMoved() {
    final id = zones.focusedZone;
    if (id == _lastFocused) return;
    _lastFocused = id;
    if (!_layer.current) return;
    if (id == null) {
      if (_layer.motion.highlighted != null) {
        _layer.command((motion, t) => motion.highlight(t, null));
      }
      return;
    }
    final index = ids.targetOf(id);
    final motion = _layer.motion;
    if (motion.highlighted != index ||
        motion.highlightedCard != _layer.built.top) {
      _layer.command((motion, t) => motion.highlight(t, index));
    }
    scroll.reveal(index);
  }

  /// An arrow past zone [id] toward [direction]: the one toward the
  /// trailing edge opens a submenu row's card, the one toward the leading
  /// edge goes back; past the first or the last row the focus stays.
  bool edge(int id, TraversalDirection direction) {
    final rtl = _layer.content.rtl;
    final into = rtl ? TraversalDirection.left : TraversalDirection.right;
    final out = rtl ? TraversalDirection.right : TraversalDirection.left;
    final index = ids.targetOf(id);
    if (direction == into &&
        _layer.built.targetAt(index)?.kind == MenuTargetKind.submenu) {
      choose(index, pending: -1);
    } else if (direction == out) {
      back(keys: true);
    }
    return true;
  }

  /// Where zone [id] is now, or null while it stands for no row.
  InputZoneFrame? frameOf(int id) {
    if (!_layer.current) return null;
    final rect = _layer.motion.targetRect(ids.targetOf(id));
    return rect == null ? null : InputZoneFrame(rect);
  }

  /// The zones of [layout]'s rows, each with the interactions [inputsOf]
  /// gives its id and target, and the semantics of its entry.
  List<InputZone<int>> zonesOf(
    MenuLayout layout,
    List<Interaction> Function(int id, MenuTarget target) inputsOf,
  ) {
    final result = <InputZone<int>>[];
    for (var i = 0; i < layout.targets.length; i++) {
      final target = layout.targets[i];
      final id = ids.idOf(i);
      result.add(
        InputZone<int>(
          id: id,
          interactions: inputsOf(id, target),
          reach: glassTargetReach,
          focusNode: switch (target.entry) {
            GlassMenuItem(:final focusNode) => focusNode,
            _ => null,
          },
          semantics: menuRowSemantics(
            target.element < 0
                ? MenuPlaced(
                    kind: target.kind == MenuTargetKind.back
                        ? MenuPlacedKind.cardHeader
                        : MenuPlacedKind.row,
                    rect: target.rect,
                    entry: target.entry,
                  )
                : layout.elements[target.element],
          ),
        ),
      );
    }
    return result;
  }
}
