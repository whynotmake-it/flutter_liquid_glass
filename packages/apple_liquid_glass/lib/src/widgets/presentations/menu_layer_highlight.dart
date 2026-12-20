import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_scope.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_parts.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_style.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_zone_ids.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The highlight of an open menu's cards: which row it shows on, from the
/// focus or the motion, and where, painted as they move.
@internal
class MenuLayerHighlight(
  final MenuLayerScope _layer, {

  /// The zones of the top card's rows.
  required final InputZonesController<int> zones,

  /// The ids of those zones.
  required final MenuZoneIds ids,
}) {
  /// Creates the highlight of the layer it is given, whose top card's rows
  /// are the zones of [zones] under [ids].
  this;

  final _slides = <int, _HighlightSlide>{};

  /// Aims the highlight of every card at the row it shows on now: one that
  /// changes rows starts sliding from one to the other on the tuning's
  /// `highlightSpring`, and one that appears or whose row is laid out again
  /// stands there at once. Called where the motion's frames, the structure
  /// or the focus change, never from paint.
  void refresh() {
    final layouts = _layer.built.layouts;
    _slides.removeWhere((card, slide) {
      final gone = card >= layouts.length;
      if (gone) slide.drop();
      return gone;
    });
    final spring = _layer.motion.tuning.highlightSpring;
    for (var card = 0; card < layouts.length; card++) {
      _slideOf(card).aim(rrectOf(card, layouts[card]), lit(card), spring);
    }
  }

  _HighlightSlide _slideOf(int card) =>
      _slides[card] ??= _HighlightSlide(_layer.motion.clock);

  /// The highlight of [card], which tells its rows whether it shows on them
  /// as it moves.
  ///
  /// A card keeps its highlight until it goes; a card opened in its place
  /// gets another.
  MenuCardHighlight cardOf(int card) => _slideOf(card);

  /// The target of [card] the highlight shows on now: the focused row of
  /// the top card while the keyboard or the mouse is in use, else the row
  /// the motion highlights (under the finger, or the one chosen).
  int? lit(int card) {
    final motion = _layer.motion;
    final built = _layer.built;
    final focused = zones.focusedZone;
    if (focused != null &&
        card == built.top &&
        _layer.current &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      return ids.targetOf(focused);
    }
    if (motion.highlightedCard != card) return null;
    final index = motion.highlighted;
    final targets = built.layouts[card].targets;
    if (index == null || index >= targets.length) return null;
    // A tapped submenu row gives way to its card at once.
    return switch (targets[index].kind) {
      MenuTargetKind.back => null,
      MenuTargetKind.submenu when !motion.isSliding => null,
      _ => index,
    };
  }

  /// The highlight of [card], laid out as [layout], filling the card's
  /// content: [style]'s builder, or [GlassMenuHighlight], given where the
  /// highlight shows as it moves, so a row changing hands rebuilds nothing.
  Widget of(MenuLayout layout, GlassMenuStyle style, int card) {
    final details = GlassMenuHighlightDetails(
      rrect: _slideOf(card),
      style: style,
    );
    final builder = style.highlightBuilder;
    return Positioned.fill(
      child: builder == null
          ? GlassMenuHighlight(details: details)
          : Builder(builder: (context) => builder(context, details)),
    );
  }

  /// Where the highlight of [card] shows in its content, with its corner
  /// radius, or null for none.
  RRect? rrectOf(int card, MenuLayout layout) {
    if (card >= _layer.built.layouts.length) return null;
    final index = lit(card);
    if (index == null || index >= layout.targets.length) return null;
    final target = layout.targets[index];
    final element = target.element < 0 ? null : layout.elements[target.element];
    final cell = switch (element?.kind) {
      MenuPlacedKind.palette ||
      MenuPlacedKind.small ||
      MenuPlacedKind.medium => true,
      _ => false,
    };
    const inset = MenuLook.highlightInset;
    final rect = cell
        ? target.rect
        : Rect.fromLTRB(
            target.rect.left + inset,
            target.rect.top,
            target.rect.right - inset,
            target.rect.bottom,
          );
    return RRect.fromRectAndRadius(
      rect,
      Radius.circular(
        cell
            ? MenuLook.cellHighlightRadius
            : math.min(rect.height / 2, _layer.motion.rowHeight / 2),
      ),
    );
  }
}

/// The highlight of one card of an open menu, as its rows hear it.
@internal
abstract interface class MenuCardHighlight() {
  /// Whether the highlight shows on the card's target [target], heard as it
  /// moves to the row or away from it.
  ValueListenable<bool> litOf(int target);
}

// The highlight of one card on its way between rows: where it shows, heard
// as it slides and as it moves to another row or goes, and which row it
// shows on.
final class _HighlightSlide(final MotionClock _clock)
    implements ValueListenable<RRect?>, MenuCardHighlight {
  this
    : _left = MotionValue<double>(0, clock: _clock),
      _top = MotionValue<double>(0, clock: _clock),
      _right = MotionValue<double>(0, clock: _clock),
      _bottom = MotionValue<double>(0, clock: _clock);

  final MotionValue<double> _left;
  final MotionValue<double> _top;
  final MotionValue<double> _right;
  final MotionValue<double> _bottom;
  final _listeners = <VoidCallback>[];
  final _lit = <int, _RowLit>{};
  RRect? _target;
  int? _row;

  List<MotionValue<double>> get _values => [_left, _top, _right, _bottom];

  @override
  ValueListenable<bool> litOf(int target) =>
      _lit[target] ??= _RowLit(this, target);

  void aim(RRect? target, int? row, Spring spring) {
    if (target == _target && row == _row) return;
    final slides = _target != null && target != null && row != _row;
    final from = _row;
    _target = target;
    _row = row;
    if (target != null) {
      final t = _clock.now;
      void place(MotionValue<double> value, double to) =>
          slides ? value.retarget(t, to, spring: spring) : value.snap(t, to);
      place(_left, target.left);
      place(_top, target.top);
      place(_right, target.right);
      place(_bottom, target.bottom);
    }
    _notify();
    if (from != row) {
      _lit[from]?._notify();
      _lit[row]?._notify();
    }
  }

  // The card is gone: it shows on no row.
  void drop() {
    final from = _row;
    _target = null;
    _row = null;
    _notify();
    _lit[from]?._notify();
  }

  @override
  RRect? get value {
    final target = _target;
    if (target == null) return null;
    return RRect.fromLTRBR(
      _left.value,
      _top.value,
      _right.value,
      _bottom.value,
      target.tlRadius,
    );
  }

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  @override
  void addListener(VoidCallback listener) {
    if (_listeners.isEmpty) {
      for (final value in _values) {
        value.addListener(_notify);
      }
    }
    _listeners.add(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
    if (_listeners.isEmpty) {
      for (final value in _values) {
        value.removeListener(_notify);
      }
    }
  }
}

// Whether a card's highlight shows on one of its rows, heard as it moves to
// the row or away from it.
final class _RowLit(final _HighlightSlide _slide, final int _target)
    implements ValueListenable<bool> {
  final _listeners = <VoidCallback>[];

  @override
  bool get value => _slide._row == _target;

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);
}
