import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/list_row_animation.dart';
import 'package:meta/meta.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassListRowAnimation;
export 'package:apple_liquid_glass/motion/animation.dart'
    show LayoutPlanner, MotionValue;

/// Plans a list change as UIKit's table animates it: every row moves on one
/// critically damped spring of response 0.3 (stiffness 438.65, damping 41.89),
/// whatever spring the change came with, and a row that leaves or arrives wears
/// [rowAnimation]'s pose.
///
/// A change outside a transaction jumps, as a `reloadData` does.
///
/// With [levelOf] and the [GlassListRowAnimation.automatic] animation, rows
/// that an outline row's expansion brings in, or its collapse takes away,
/// move as a UIKit collection view list moves them: a run of outline rows
/// deeper than the outline
/// row right above it comes out from under that row,
/// stacked up by the run's height, and slides to its place, shown only where
/// the run stands (UIKit's hiding mask, which grows from nothing as the rows
/// below make room); a collapse slides the run back under the row. Every row
/// of such a change moves on the list's spring, critically damped at 0.25
/// (stiffness 631.65, damping 50.27).
///
/// Measured on the iOS 27.2 simulator: the table spring and poses (list-api
/// passport, "Table animations") and the outline's expansion (lists passport,
/// "Accessory glyphs, outline rows and expand animation").
///
/// See also:
///
///  * [GlassListRowAnimation], how a row leaves or arrives.
///  * [ListEditMotion], a row's change into editing.
///  * [OutlineDisclosureMotion], the turn of an outline's chevron.
@immutable
final class const ListRowPlanner({
  /// How rows leave and arrive.
  final GlassListRowAnimation rowAnimation = GlassListRowAnimation.automatic,

  /// The outline level of the row of an id, null for a row that takes no part
  /// in an outline; null itself where the rows make no outline.
  ///
  /// A row that heads an outline section without being a level of it (a header
  /// row) is level -1.
  final int? Function(Object id)? levelOf,
}) extends LayoutPlanner {
  /// Plans changes with [rowAnimation].
  this;

  // UIKit's collection view list spring, critically damped at 0.25, which
  // an outline's rows move on as a row expands or collapses.
  static const _listSpring = Spring.response(0.25, dampingRatio: 1);
  static const _fade = MotionPose(opacity: 0);
  static const _right = MotionPose(offsetFraction: Offset(1, 0), opacity: 0);
  static const _left = MotionPose(offsetFraction: Offset(-1, 0), opacity: 0);

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) {
    final outline = change.animation == null
        ? const <Object, LayoutPlan>{}
        : _outline(change);
    final spring = change.animation == null
        ? null
        : outline.isEmpty
        ? ListRowPlannerInternal.tableSpring
        : _listSpring;
    final remaining = [
      for (final entry in change.entries.values)
        switch (entry) {
          LayoutStaying(:final to) || LayoutEntering(:final to) => to,
          LayoutLeaving() => null,
        },
    ].nonNulls;
    // A row that stays only because the rows below cover it fades where
    // none is below it.
    bool covered(Rect from) =>
        remaining.any((to) => to.bottom > from.bottom + 0.5);
    return {
      for (final MapEntry(:key, :value) in change.entries.entries)
        key:
            outline[key] ??
            switch (value) {
              LayoutStaying() => LayoutPlan(animation: spring),
              LayoutEntering(:final to) => _enter(to, spring),
              LayoutLeaving(:final from) => _leave(
                from,
                spring,
                covered: covered(from),
              ),
            },
    };
  }

  // The plans of the rows an outline row's expansion or collapse moves:
  // each run of rows that arrive, or leave, right under a row that stays
  // and is shallower in the outline than all of them.
  Map<Object, LayoutPlan> _outline(LayoutChange change) {
    final levelOf = this.levelOf;
    if (levelOf == null || rowAnimation != GlassListRowAnimation.automatic) {
      return const {};
    }
    final arriving = <(Object, Rect)>[];
    final leaving = <(Object, Rect)>[];
    final staying = <(Object, Rect, Rect)>[];
    for (final MapEntry(:key, :value) in change.entries.entries) {
      switch (value) {
        case LayoutEntering(:final to):
          arriving.add((key, to));
        case LayoutLeaving(:final from):
          leaving.add((key, from));
        case LayoutStaying(:final from, :final to):
          staying.add((key, from, to));
      }
    }
    final plans = <Object, LayoutPlan>{};
    for (final run in _runs(arriving)) {
      final top = run.first.$2.top;
      final parent = staying.where((row) => _meets(row.$3.bottom, top));
      if (!_under(parent, run, levelOf)) continue;
      final region = _region(run);
      for (final (id, to) in run) {
        plans[id] = LayoutPlan(
          animation: _listSpring,
          origin: to.translate(0, -region.height),
          mask: region,
        );
      }
    }
    for (final run in _runs(leaving)) {
      final top = run.first.$2.top;
      final parent = staying.where((row) => _meets(row.$2.bottom, top));
      if (!_under(parent, run, levelOf)) continue;
      // The run goes under its row where that row stands after the change.
      final shift = parent.first.$3.bottom - parent.first.$2.bottom;
      final region = _region(run).translate(0, shift);
      for (final (id, from) in run) {
        plans[id] = LayoutPlan(
          animation: _listSpring,
          destination: from.translate(0, shift - region.height),
          mask: region,
        );
      }
    }
    return plans;
  }

  static bool _meets(double edge, double top) => (edge - top).abs() <= 0.5;

  // Whether [run] stands right under the one row of [parent], all of it
  // deeper in the outline than that row.
  static bool _under(
    Iterable<(Object, Rect, Rect)> parent,
    List<(Object, Rect)> run,
    int? Function(Object id) levelOf,
  ) {
    if (parent.length != 1) return false;
    final level = levelOf(parent.first.$1);
    if (level == null) return false;
    return run.every((row) => (levelOf(row.$1) ?? level) > level);
  }

  // The rows of [rows] that touch, top to bottom, in runs.
  static List<List<(Object, Rect)>> _runs(List<(Object, Rect)> rows) {
    rows.sort((a, b) => a.$2.top.compareTo(b.$2.top));
    final runs = <List<(Object, Rect)>>[];
    for (final row in rows) {
      if (runs.isNotEmpty && _meets(runs.last.last.$2.bottom, row.$2.top)) {
        runs.last.add(row);
      } else {
        runs.add([row]);
      }
    }
    return runs;
  }

  static Rect _region(List<(Object, Rect)> run) =>
      run.map((row) => row.$2).reduce((a, b) => a.expandToInclude(b));

  LayoutPlan _enter(Rect to, Spring? spring) {
    final up = to.translate(0, -to.height);
    return switch (rowAnimation) {
      GlassListRowAnimation.none => const LayoutPlan(),
      GlassListRowAnimation.fade => LayoutPlan(
        animation: spring,
        absent: _fade,
      ),
      GlassListRowAnimation.right => LayoutPlan(
        animation: spring,
        absent: _right,
      ),
      GlassListRowAnimation.left => LayoutPlan(
        animation: spring,
        absent: _left,
      ),
      GlassListRowAnimation.top || GlassListRowAnimation.automatic =>
        LayoutPlan(animation: spring, origin: up),
      GlassListRowAnimation.bottom => LayoutPlan(
        animation: spring,
        origin: to.translate(0, to.height),
      ),
      GlassListRowAnimation.middle => LayoutPlan(
        animation: spring,
        origin: to.translate(0, -to.height / 2),
        absent: _fade,
      ),
    };
  }

  LayoutPlan _leave(
    Rect from,
    Spring? spring, {
    required bool covered,
  }) => switch (rowAnimation) {
    GlassListRowAnimation.none => const LayoutPlan(),
    GlassListRowAnimation.fade => LayoutPlan(animation: spring, absent: _fade),
    GlassListRowAnimation.right => LayoutPlan(
      animation: spring,
      absent: _right,
    ),
    GlassListRowAnimation.left => LayoutPlan(animation: spring, absent: _left),
    GlassListRowAnimation.top => LayoutPlan(
      animation: spring,
      destination: from.translate(0, -from.height),
    ),
    GlassListRowAnimation.bottom ||
    GlassListRowAnimation.automatic => LayoutPlan(
      animation: spring,
      absent: covered ? MotionPose.identity : _fade,
    ),
    GlassListRowAnimation.middle => LayoutPlan(
      animation: spring,
      destination: from.translate(0, -from.height / 2),
      absent: _fade,
    ),
  };

  @override
  bool operator ==(Object other) =>
      other is ListRowPlanner &&
      other.rowAnimation == rowAnimation &&
      other.levelOf == levelOf;

  @override
  int get hashCode => Object.hash(rowAnimation, levelOf);

  @override
  String toString() =>
      'ListRowPlanner($rowAnimation${levelOf == null ? '' : ', has levelOf'})';
}

/// Package-internal members of [ListRowPlanner].
@internal
extension ListRowPlannerInternal on ListRowPlanner {
  /// UIKit's table spring, critically damped at 0.3.
  ///
  /// Measured on the iOS 27.2 simulator (list-api passport, "Table
  /// animations").
  static const tableSpring = Spring.response(0.3, dampingRatio: 1);
}

/// A list row's change into and out of editing: [progress] runs from 0,
/// out of editing, to 1 on UIKit's table spring, critically damped at 0.3,
/// which moves the content, slides and fades the edit control in and
/// fades the reorder control.
///
/// Measured on the iOS 27.2 simulator (list-api passport, "Table animations").
///
/// See also:
///
///  * [ListRowPlanner], which moves the rows around it.
final class ListEditMotion({super.clock}) extends Motion {
  /// Creates the motion of a row out of editing.
  this;

  /// How far the row has gone into editing.
  late final progress = own(MotionValue<double>(0));

  /// The row goes into editing, or out of it, at time [t]: on the spring
  /// when [animated], at once otherwise.
  void edit(double t, {required bool editing, required bool animated}) {
    advance(t);
    final target = editing ? 1.0 : 0.0;
    if (animated) {
      progress.retarget(t, target, spring: ListRowPlannerInternal.tableSpring);
    } else {
      progress.snap(t, target);
    }
  }

  /// Whether the row rests out of editing.
  bool get restsOut =>
      progress.target == 0 && progress.valueAt(now) <= MotionRest.opacity;
}

/// The turn of an outline row's disclosure chevron: 0 pointing forward, 1
/// pointing down, a quarter turn on the critically damped 0.25 s spring a
/// UIKit collection view list moves on, not the 0.3 s table spring of the
/// rows ([ListEditMotion]).
///
/// Measured on the iOS 27.2 simulator (lists passport, "Accessory glyphs,
/// outline rows and expand animation").
///
/// See also:
///
///  * [ListRowPlanner], which moves the outline's rows.
final class OutlineDisclosureMotion({required var bool _expanded, super.clock})
    extends Motion {
  /// Creates the turn of a row that is expanded or not.
  this;

  static const _list = Spring.response(0.25);

  /// How far the chevron has turned toward pointing down.
  late final turn = own(MotionValue<double>(_expanded ? 1 : 0));

  /// The row expands or collapses at time [t].
  void expand(double t, {required bool expanded}) {
    advance(t);
    if (expanded == _expanded) return;
    final turn = this.turn;
    _expanded = expanded;
    turn.retarget(t, expanded ? 1 : 0, spring: _list);
  }
}
