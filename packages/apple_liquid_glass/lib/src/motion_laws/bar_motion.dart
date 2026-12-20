import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/bar_frames.dart';
import 'package:apple_liquid_glass/src/motion_laws/bar_transition.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

// A capsule's identity across layouts: the key of its item in the
// capsules' layout motion.
final class _Capsule(
  var Object id,
  final Object? segment, {
  required final bool anonymous,
}) {
  bool apart = false;

  // Whether, leaving apart, it carries its items at its own opacity: they
  // do not fade on their own as well. Items born in place already show.
  bool carries = false;
}

final class _Planner(
  final Map<Object, LayoutPlan> Function(LayoutChange change) _plan,
) extends LayoutPlanner {
  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) => _plan(change);
}

/// The motion of a glass bar's items as they change: iOS 27's toolbar and
/// navigation bar item transition. The bar's glass is drawn by its
/// `GlassContainer`; this law moves what stands on it.
///
/// Feed it layouts with [setLayout]. Items that stay travel to their new
/// place; new items appear at the old center of their capsule, at a fifth of
/// their size, blurred and transparent, and grow into place; leaving items
/// shrink, blur and fade into the new center of their capsule. An item that
/// takes the place of another, in a capsule whose other items stay where
/// they stand, changes with it in place instead: each blurs, shrinks and
/// fades where the other stands. Every value retargets from its current
/// state, so a change in the middle of another change is continuous.
///
/// Those centers come from the capsules the items stand in, paired across a
/// change within their [GlassBarCapsuleLayout.segment] by id, or the
/// nearest anonymous one: a new capsule grows out of the nearest capsule of
/// its segment that stays, its items appearing at the fitted box's center,
/// and a capsule that goes shrinks into it, its items with it. A capsule
/// with no survivor on its side appears or leaves in place
/// ([BarCapsuleFrame.apart]), carrying its items' presence and swell. The
/// items swell with their capsule as its items change.
///
/// [setDrift] leans the items part of the way toward another layout without
/// changing the layout itself, as a navigation bar does during an
/// interactive pop; the next [setLayout] starts from where the drift put
/// them.
///
/// Times are seconds, positions logical pixels in the bar's own space.
///
/// Measured on an iPhone 16 Pro: the birth and death law (bars passport,
/// "Spec - the birth and death law"); the values are [BarTransition]'s.
@internal
final class BarItemMotion({
  /// The tuning of the latest change.
  var BarTransition spec = BarTransition.standard,
  super.clock,
}) extends Motion {
  /// Creates the motion with [spec].
  this;

  // The spec a change runs on: [spec], or its reduced form under Reduce
  // Motion.
  BarTransition get _spec => traits.reduceMotion ? spec.reduced : spec;

  late final LayoutMotion _capsules = own(
    LayoutMotion(planner: _Planner(_planCapsules)),
  );
  late final LayoutMotion _items = own(
    LayoutMotion(planner: _Planner(_planItems)),
  );
  final Map<Object, _Capsule> _capsuleOf = {};
  final Map<_Capsule, ({MotionValue<double> w, MotionValue<double> h})>
  _pulses = {};
  bool _hasLayout = false;
  Map<_Capsule, Rect> _driftTo = const {};
  List<GlassBarCapsuleLayout>? _driftPaired;
  double _drift = 0;

  // Valid only inside setLayout: the planners run inside its two layout
  // calls and read what it paired.
  Map<_Capsule, GlassBarCapsuleLayout> _layoutOf = const {};
  Map<Object, _Capsule> _nextCapsuleOf = const {};
  Map<_Capsule, Offset> _births = const {};
  Map<_Capsule, Offset> _deaths = const {};
  Map<_Capsule, Offset> _oldCenters = const {};
  Set<_Capsule> _bornInPlace = const {};
  Map<Object, Offset> _swapCenters = const {};
  Map<Object, Rect> _froms = const {};

  Iterable<_Capsule> get _all => _capsules.ids.cast<_Capsule>();

  @override
  void didAdvance(double t) {
    for (final c in _all) {
      if (c.apart && !_capsules.isLeaving(c) && _capsules.presenceRests(c)) {
        c.apart = false;
        c.carries = false;
      }
    }
    final gone = [
      for (final c in _pulses.keys)
        if (!_capsules.contains(c)) c,
    ];
    for (final c in gone) {
      final pulse = _pulses.remove(c)!;
      disown(pulse.w);
      disown(pulse.h);
      unschedule((#swell, c));
      unschedule((#swellW, c));
      unschedule((#swellH, c));
    }
  }

  /// Pairs the capsules of [layout] (all but [skip]) with the [candidates]
  /// that continue into them: a capsule with an id continues the
  /// candidate of its segment with that id, an anonymous one the anonymous
  /// candidate of its segment whose place ([from]) lies nearest, nearest
  /// pairs first.
  Map<int, _Capsule> _pair(
    List<GlassBarCapsuleLayout> layout,
    List<_Capsule> candidates,
    Rect Function(_Capsule c) from, {
    Set<int> skip = const {},
  }) {
    final out = <int, _Capsule>{};
    final taken = <_Capsule>{};
    for (var k = 0; k < layout.length; k++) {
      final c = layout[k];
      if (c.anonymous || skip.contains(k)) continue;
      for (final candidate in candidates) {
        if (!candidate.anonymous &&
            candidate.id == c.id &&
            candidate.segment == c.segment &&
            !taken.contains(candidate)) {
          out[k] = candidate;
          taken.add(candidate);
          break;
        }
      }
    }
    final pairs = <(double, int, int)>[];
    for (var k = 0; k < layout.length; k++) {
      final c = layout[k];
      if (!c.anonymous || skip.contains(k)) continue;
      for (var n = 0; n < candidates.length; n++) {
        final candidate = candidates[n];
        if (!candidate.anonymous || candidate.segment != c.segment) continue;
        pairs.add(((from(candidate).center - c.rect.center).distance, k, n));
      }
    }
    pairs.sort(
      (a, b) => switch (a.$1.compareTo(b.$1)) {
        0 => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$3.compareTo(b.$3),
        final order => order,
      },
    );
    for (final (_, k, n) in pairs) {
      final candidate = candidates[n];
      if (out.containsKey(k) || taken.contains(candidate)) continue;
      out[k] = candidate;
      taken.add(candidate);
    }
    return out;
  }

  /// The box of [size] at [center] moved and cut to lie inside [into]:
  /// each axis at most as long as [into]'s, as near [center] as it fits.
  static Rect _inside(Size size, Offset center, Rect into) {
    final w = math.min(size.width, into.width);
    final h = math.min(size.height, into.height);
    double fit(double v, double lo, double hi) =>
        math.min(math.max(v, lo), math.max(lo, hi));
    return Rect.fromCenter(
      center: Offset(
        fit(center.dx, into.left + w / 2, into.right - w / 2),
        fit(center.dy, into.top + h / 2, into.bottom - h / 2),
      ),
      width: w,
      height: h,
    );
  }

  /// Whether a capsule of [size] grows out of (or shrinks into) a survivor
  /// whose box is [into] rather than appearing (or leaving) in place.
  bool _fits(Size size, Rect into) =>
      _spec.grows &&
      !_spec.inPlace &&
      (!_spec.oversizedInPlace ||
          (size.width <= into.width + 1e-6 &&
              size.height <= into.height + 1e-6));

  Rect _shrunk(Rect box) => Rect.fromCenter(
    center: box.center,
    width: box.width * _spec.appearScale,
    height: box.height * _spec.appearScale,
  );

  void _startPulse(_Capsule c, Size size, double t) {
    final pulse = _pulses[c] ??= (
      w: own(
        MotionValue<double>(
          1,
          restDistance: () =>
              MotionRest.scale(_capsules.laidOut(c)?.width ?? 1),
        ),
      ),
      h: own(
        MotionValue<double>(
          1,
          restDistance: () =>
              MotionRest.scale(_capsules.laidOut(c)?.height ?? 1),
        ),
      ),
    );
    unschedule((#swellH, c));
    unschedule((#swellW, c));
    final scaleW = _spec.pulseScaleFor(size.width);
    final scaleH = _spec.pulseScaleFor(size.height);
    at(t + _spec.pulseDelay, (t) {
      pulse.w.retarget(t, scaleW, spring: _spec.pulseUpSpring);
      pulse.h.retarget(t, scaleH, spring: _spec.pulseUpSpring);
      at(
        t + _spec.pulseHeightDownDelay,
        (t) => pulse.h.retarget(t, 1, spring: _spec.pulseHeightDownSpring),
        slot: (#swellH, c),
      );
      at(
        t + _spec.pulseWidthDownDelay,
        (t) => pulse.w.retarget(t, 1, spring: _spec.pulseWidthDownSpring),
        slot: (#swellW, c),
      );
    }, slot: (#swell, c));
  }

  Size _pulseAt(_Capsule c) {
    final pulse = _pulses[c];
    if (pulse == null) return const Size(1, 1);
    return Size(pulse.w.valueAt(now), pulse.h.valueAt(now));
  }

  Offset _driftOf(_Capsule c) {
    final toward = _driftTo[c];
    if (toward == null || _capsules.isLeaving(c) || _drift == 0) {
      return Offset.zero;
    }
    return (toward.center - _capsules.item(c).rect.center) * _drift;
  }

  /// Leans every capsule that [toward] also has (paired as [setLayout]
  /// pairs them) [amount] of the way from where it is toward its box there,
  /// its items riding along; null or 0 removes the lean at once.
  ///
  /// The lean is drawn on top of the motion, a pure function of [amount];
  /// a [setLayout] while leaning starts from the leaning capsules. The
  /// pairing is kept while [toward] is the same list and the layout has
  /// not changed, so a lean that follows a gesture pairs once.
  void setDrift(List<GlassBarCapsuleLayout>? toward, double amount) {
    if (toward == null || amount == 0) {
      _driftTo = const {};
      _driftPaired = null;
      _drift = 0;
      changed();
      return;
    }
    if (!identical(toward, _driftPaired)) {
      _driftPaired = toward;
      final live = [
        for (final c in _all)
          if (!_capsules.isLeaving(c)) c,
      ];
      _driftTo = {
        for (final MapEntry(key: k, value: c) in _pair(
          toward,
          live,
          (c) => _capsules.laidOut(c)!,
        ).entries)
          c: toward[k].rect,
      };
    }
    _drift = amount;
    changed();
  }

  /// Whether capsules lean toward a [setDrift] layout.
  bool get isDrifting => _drift != 0 && _driftTo.isNotEmpty;

  /// The box [rest] of the capsule [item] stands in leans to under
  /// [setDrift]: [rest] itself while that capsule does not lean.
  Rect leaning(Object item, Rect rest) {
    final c = _capsuleOf[item];
    final toward = _driftTo[c];
    if (c == null || toward == null || _capsules.isLeaving(c) || _drift == 0) {
      return rest;
    }
    return Rect.lerp(rest, toward, _drift)!;
  }

  /// Ends a [setDrift] lean at time [t] without a jump: the capsules spring
  /// home from where they lean, on the spring they last moved on.
  void endDrift(double t) {
    advance(t);
    _keepDrift(t, commit: false);
  }

  void _keepDrift(double t, {required bool commit}) {
    _driftPaired = null;
    if (isDrifting) {
      final riding = <Object, Rect>{
        for (final id in _items.ids)
          if (!_items.isLeaving(id))
            if (_capsuleOf[id] case final c?)
              if (_driftOf(c) case final d when d != Offset.zero)
                id: _items.item(id).rect.shift(d),
      };
      for (final MapEntry(key: id, value: rect) in riding.entries) {
        _items.placeItem(t, id, rect, snap: commit);
      }
      for (final MapEntry(key: c, value: to) in _driftTo.entries) {
        if (!_capsules.contains(c) || _capsules.isLeaving(c)) continue;
        final drawn = Rect.lerp(_capsules.item(c).rect, to, _drift)!;
        _capsules.placeItem(t, c, drawn, snap: commit);
      }
    }
    _driftTo = const {};
    _drift = 0;
    changed();
  }

  /// Moves [items] and the capsules they stand in by [offset] at [t], each
  /// on its course ([LayoutMotion.shiftItem]): a field and its close button
  /// kept above a keyboard that moves after their change started. Leaving
  /// items stay where they are.
  void shiftItems(double t, Iterable<Object> items, Offset offset) {
    advance(t);
    final capsules = <_Capsule>{};
    for (final id in items) {
      if (!_items.contains(id) || _items.isLeaving(id)) continue;
      _items.shiftItem(t, id, offset);
      if (_capsuleOf[id] case final c? when !_capsules.isLeaving(c)) {
        capsules.add(c);
      }
    }
    for (final c in capsules) {
      _capsules.shiftItem(t, c, offset);
    }
    changed();
  }

  /// Moves every capsule and the items in it, those leaving too, by what
  /// [offsetOf] gives its segment at [t], each on its course: a bar of another
  /// width, whose capsules go with the end they stand at.
  void shiftSegments(double t, Offset Function(Object? segment) offsetOf) {
    advance(t);
    for (final c in _all) {
      _capsules.shiftItem(t, c, offsetOf(c.segment));
    }
    for (final id in _items.ids) {
      if (_capsuleOf[id] case final c?) {
        _items.shiftItem(t, id, offsetOf(c.segment));
      }
    }
    changed();
  }

  /// Shows [layout] from time [t], under [transition] when given; with
  /// [animated] false (and on the first layout) everything snaps; under
  /// Reduce Motion the change runs on [BarTransition.reduced].
  ///
  /// A capsule that comes in place travels in from its box in [from], the
  /// capsule of the same id there, its items from theirs, when [from] has
  /// it.
  void setLayout(
    double t,
    List<GlassBarCapsuleLayout> layout, {
    bool animated = true,
    BarTransition? transition,
    List<GlassBarCapsuleLayout> from = const [],
  }) {
    if (transition != null) spec = transition;
    advance(t);
    _capsuleOf.removeWhere((id, _) => !_items.contains(id));
    if (!_hasLayout || !animated) {
      _hasLayout = true;
      _snap(t, layout);
      return;
    }
    _keepDrift(t, commit: true);
    final live = [
      for (final c in _all)
        if (!_capsules.isLeaving(c)) c,
    ];
    // A bar that crossfades in place continues no capsule: every one goes
    // and every one comes.
    final paired = _spec.inPlace
        ? <int, _Capsule>{}
        : _pair(layout, live, (c) => _capsules.laidOut(c)!);
    final leaving = [
      for (final c in _all)
        if (_capsules.isLeaving(c)) c,
    ];
    if (!_spec.inPlace) {
      paired.addAll(
        _pair(
          layout,
          leaving,
          (c) => _capsules.item(c).rect,
          skip: paired.keys.toSet(),
        ),
      );
    }
    final resolved = [
      for (var k = 0; k < layout.length; k++)
        if (paired[k] case final existing?)
          existing
        else
          _Capsule(
            layout[k].id,
            layout[k].segment,
            anonymous: layout[k].anonymous,
          ),
    ];
    for (var k = 0; k < layout.length; k++) {
      if (resolved[k].anonymous) resolved[k].id = layout[k].id;
    }
    final liveIds = {for (final c in resolved) c.id};
    for (final c in _all) {
      if (!resolved.contains(c) && liveIds.contains(c.id)) {
        c.id = GlassBarDepartedId(c.id);
      }
    }
    _layoutOf = {
      for (var k = 0; k < layout.length; k++) resolved[k]: layout[k],
    };
    _nextCapsuleOf = {
      for (var k = 0; k < layout.length; k++)
        for (final item in layout[k].items) item.id: resolved[k],
    };
    _swapCenters = _swaps(layout, paired);
    _froms = {
      for (final capsule in from) ...{
        capsule.id: capsule.rect,
        for (final item in capsule.items) item.id: item.rect,
      },
    };
    _capsules.layout(t, {
      for (var k = 0; k < layout.length; k++) resolved[k]: layout[k].rect,
    }, animation: _spec.frameAnimation);
    _items.layout(t, {
      for (final c in layout)
        for (final item in c.items) item.id: item.rect,
    }, animation: _spec.contentAnimation);
    _capsuleOf.addAll(_nextCapsuleOf);
    _layoutOf = const {};
    _nextCapsuleOf = const {};
    _swapCenters = const {};
    _froms = const {};
  }

  /// Where the items that change in place meet: in a capsule that
  /// continues with as many items as before, of which some stay where
  /// they stand in its row, an item that takes the place of one that
  /// leaves appears where that one stood, and the one that leaves fades
  /// where the new one stands - a button whose icon changed, beside
  /// buttons that did not. Keyed by both items' ids.
  Map<Object, Offset> _swaps(
    List<GlassBarCapsuleLayout> layout,
    Map<int, _Capsule> paired,
  ) {
    final out = <Object, Offset>{};
    for (final MapEntry(key: k, value: capsule) in paired.entries) {
      final before = [
        for (final MapEntry(key: id, value: c) in _capsuleOf.entries)
          if (c == capsule && !_items.isLeaving(id)) (id, _items.laidOut(id)!),
      ]..sort((a, b) => a.$2.left.compareTo(b.$2.left));
      final after = [
        for (final item in layout[k].items) (item.id, item.rect),
      ]..sort((a, b) => a.$2.left.compareTo(b.$2.left));
      if (before.length != after.length) continue;
      final was = {for (final (id, _) in before) id};
      final now = {for (final (id, _) in after) id};
      final swaps = <Object, Offset>{};
      var stays = false;
      var inOrder = true;
      for (var i = 0; i < before.length; i++) {
        final (old, from) = before[i];
        final (next, to) = after[i];
        if (old == next) {
          stays = true;
        } else if (now.contains(old) || was.contains(next)) {
          inOrder = false;
        } else {
          swaps[next] = from.center;
          swaps[old] = to.center;
        }
      }
      if (stays && inOrder) out.addAll(swaps);
    }
    return out;
  }

  Map<Object, LayoutPlan> _planCapsules(LayoutChange change) {
    if (change.animation == null) return const {};
    final animation = _spec.frameAnimation;
    final entries = change.entries;
    final survivors = {
      for (final MapEntry(:key, :value) in entries.entries)
        if (value case final LayoutStaying staying) key as _Capsule: staying,
    };
    (_Capsule, Rect)? nearestSurvivor(
      Object? segment,
      Offset from, {
      required bool after,
    }) {
      (_Capsule, Rect)? best;
      var distance = double.infinity;
      for (final MapEntry(key: c, value: entry) in survivors.entries) {
        if (c.segment != segment) continue;
        final d = (entry.to.center - from).distance;
        if (d < distance) {
          distance = d;
          best = (c, after ? entry.to : entry.shown);
        }
      }
      return best;
    }

    final plans = <Object, LayoutPlan>{};
    final births = <_Capsule, Offset>{};
    final bornInPlace = <_Capsule>{};
    final hosts = <_Capsule>{};
    final birthSegments = <Object?>{};
    final pulses = <_Capsule, Size>{};
    for (final MapEntry(:key, value: entry) in entries.entries) {
      if (entry is! LayoutEntering || entry.shown != null) continue;
      final c = key as _Capsule;
      final to = entry.to;
      final (host, source) =
          nearestSurvivor(c.segment, to.center, after: false) ??
          (null, Rect.zero);
      if (host != null && _fits(to.size, source)) {
        final box = _inside(to.size, to.center, source);
        births[c] = box.center;
        hosts.add(host);
        birthSegments.add(c.segment);
        plans[c] = LayoutPlan(
          animation: animation,
          delay: _spec.frameDelay,
          origin: _shrunk(box),
        );
        pulses[c] = to.size;
      } else {
        c.apart = true;
        c.carries = !_spec.grows;
        bornInPlace.add(c);
        plans[c] = _spec.appearsAtOnce
            ? const LayoutPlan()
            : LayoutPlan(
                animation: animation,
                delay: _spec.segmentDelay,
                origin: _froms[_layoutOf[c]?.id],
              );
      }
    }
    final deaths = <_Capsule, Offset>{};
    for (final MapEntry(:key, value: entry) in entries.entries) {
      if (entry is! LayoutLeaving) continue;
      final c = key as _Capsule;
      final here = entry.shown.center;
      final size = entry.from.size;
      final (host, sink) =
          nearestSurvivor(c.segment, here, after: true) ?? (null, Rect.zero);
      if (host == null || !_fits(size, sink)) {
        c.apart = true;
        c.carries = _spec.inPlace || !_spec.grows;
        plans[c] = LayoutPlan(animation: animation, delay: _spec.segmentDelay);
        continue;
      }
      final box = _inside(size, here, sink);
      deaths[c] = box.center;
      hosts.add(host);
      plans[c] = LayoutPlan(
        animation: animation,
        delay: _spec.frameDelay,
        destination: _shrunk(box),
        restDistance: () => _landing,
      );
    }
    for (final MapEntry(:key, value: entry) in entries.entries) {
      if (entry is LayoutLeaving || plans.containsKey(key)) {
        continue;
      }
      final c = key as _Capsule;
      final target = _layoutOf[c]!;
      final moves = _capsules.laidOut(c) != target.rect;
      final changed = hosts.contains(c) || _itemsChanged(c, target.items);
      plans[c] = LayoutPlan(
        animation: animation,
        delay: entry is LayoutEntering && c.apart
            ? _spec.segmentDelay
            : birthSegments.contains(c.segment) && moves
            ? _spec.birthStaggerDelay
            : _spec.frameDelay,
      );
      if (changed) pulses[c] = target.rect.size;
    }
    for (final MapEntry(key: c, value: size) in pulses.entries) {
      _startPulse(c, size, change.time);
    }
    _births = births;
    _deaths = deaths;
    _bornInPlace = bornInPlace;
    _oldCenters = {
      for (final MapEntry(key: c, value: entry) in survivors.entries)
        c: entry.shown.center,
    };
    return plans;
  }

  // Finer than the visible rest: the device replacement replay keeps the
  // remaining capsules' centers within 1.2 pt rms only when a shrunk
  // capsule is dropped at a 0.05 pt landing or later (0.1 pt gives 1.31).
  static const double _landing = 0.05;

  bool _itemsChanged(_Capsule capsule, List<GlassBarItemLayout> items) {
    final next = {for (final i in items) i.id};
    final before = [
      for (final id in _items.ids)
        if (identical(_capsuleOf[id], capsule) &&
            (!_items.isLeaving(id) || next.contains(id)))
          id,
    ];
    if (before.length != items.length) return true;
    for (var k = 0; k < items.length; k++) {
      if (before[k] != items[k].id) return true;
    }
    return false;
  }

  Map<Object, LayoutPlan> _planItems(LayoutChange change) {
    if (change.animation == null) return const {};
    final animation = _spec.contentAnimation;
    final delay = _spec.contentDelay;
    final plans = <Object, LayoutPlan>{};
    for (final MapEntry(key: id, value: entry) in change.entries.entries) {
      switch (entry) {
        case LayoutLeaving(:final from, :final shown):
          final c = _capsuleOf[id];
          final end =
              _swapCenters[id] ??
              (c == null ? null : _deaths[c] ?? _layoutOf[c]?.rect.center) ??
              shown.center;
          plans[id] = LayoutPlan(
            animation: animation,
            delay: delay,
            destination: Rect.fromCenter(
              center: end,
              width: from.width,
              height: from.height,
            ),
          );
        case LayoutEntering(:final to, shown: null):
          final c = _nextCapsuleOf[id]!;
          if (_bornInPlace.contains(c)) {
            plans[id] = switch (_froms[id]) {
              final from? => LayoutPlan(
                animation: animation,
                delay: delay,
                origin: from,
              ),
              null => const LayoutPlan(),
            };
            continue;
          }
          final start =
              _swapCenters[id] ?? _oldCenters[c] ?? _births[c] ?? to.center;
          plans[id] = LayoutPlan(
            animation: animation,
            delay: delay,
            origin: Rect.fromCenter(
              center: start,
              width: to.width,
              height: to.height,
            ),
          );
        case LayoutEntering() || LayoutStaying():
          plans[id] = LayoutPlan(animation: animation, delay: delay);
      }
    }
    return plans;
  }

  void _snap(double t, List<GlassBarCapsuleLayout> layout) {
    setDrift(null, 0);
    for (final MapEntry(key: c, value: pulse) in _pulses.entries) {
      disown(pulse.w);
      disown(pulse.h);
      unschedule((#swell, c));
      unschedule((#swellW, c));
      unschedule((#swellH, c));
    }
    _pulses.clear();
    final capsules = [
      for (final c in layout) _Capsule(c.id, c.segment, anonymous: c.anonymous),
    ];
    _capsules.layout(t, {
      for (var k = 0; k < layout.length; k++) capsules[k]: layout[k].rect,
    }, animation: Spring.immediate);
    _items.layout(t, {
      for (final c in layout)
        for (final item in c.items) item.id: item.rect,
    }, animation: Spring.immediate);
    _capsuleOf.clear();
    for (var k = 0; k < layout.length; k++) {
      for (final item in layout[k].items) {
        _capsuleOf[item.id] = capsules[k];
      }
    }
  }

  /// The capsules at the current time, leaving ones included.
  List<BarCapsuleFrame> get capsules => [
    for (final c in _all) _capsuleFrame(c),
  ];

  /// The capsule [item] stands in at the current time, or null when it stands
  /// in none.
  BarCapsuleFrame? capsuleOf(Object item) {
    final capsule = _capsuleOf[item];
    return capsule != null && _capsules.contains(capsule)
        ? _capsuleFrame(capsule)
        : null;
  }

  BarCapsuleFrame _capsuleFrame(_Capsule c) => BarCapsuleFrame(
    c.id,
    _drawn(c),
    leaving: _capsules.isLeaving(c),
    segment: c.segment,
    opacity: c.apart ? _capsules.presence(c).clamp(0.0, 1.0) : 1,
    apart: c.apart,
  );

  /// The swell of a capsule that appears or leaves in place, per axis.
  Offset _apartScale(_Capsule c) {
    if (!c.apart) return const Offset(1, 1);
    final rest = 1 - _capsules.presence(c);
    final target = _capsules.laidOut(c)!;
    return Offset(
      1 + (_spec.pulseScaleFor(target.width) - 1) * rest,
      1 + (_spec.pulseScaleFor(target.height) - 1) * rest,
    );
  }

  Rect _drawn(_Capsule c) {
    var rect = _capsules.item(c).rect;
    final model = _capsules.laidOut(c);
    final pulse = _pulses[c];
    if (pulse != null && model != null) {
      rect = Rect.fromCenter(
        center: rect.center,
        width: rect.width + (pulse.w.valueAt(now) - 1) * model.width,
        height: rect.height + (pulse.h.valueAt(now) - 1) * model.height,
      );
    }
    final toward = _driftTo[c];
    if (toward != null && !_capsules.isLeaving(c) && _drift != 0) {
      rect = Rect.lerp(rect, toward, _drift)!;
    }
    final apart = _apartScale(c);
    return Rect.fromCenter(
      center: rect.center,
      width: math.max(0, rect.width * apart.dx),
      height: math.max(0, rect.height * apart.dy),
    );
  }

  /// The items at the current time, leaving ones included.
  List<BarItemFrame> get items => [
    for (final id in _items.ids)
      if (_frameOf(id) case final frame?) frame,
  ];

  BarItemFrame? _frameOf(Object id) {
    final capsule = _capsuleOf[id];
    if (capsule == null) return null;
    final present = _capsules.contains(capsule);
    if (capsule.apart && !present) return null;
    final leaving = _items.isLeaving(id);
    final riding = present && !_capsules.isLeaving(capsule);
    final p = _items.presence(id);
    var center =
        _items.item(id).rect.center +
        (riding && !leaving ? _driftOf(capsule) : Offset.zero);
    var scale =
        lerpDouble(_spec.appearScale, 1, p)! *
        (riding ? _pulseAt(capsule).height : 1);
    var presence = p.clamp(0.0, 1.0);
    var blur = math.max<double>(0, _spec.appearBlur * (1 - p));
    if (capsule.apart) {
      final q = _capsules.presence(capsule);
      final f = _apartScale(capsule);
      final origin = _capsules.item(capsule).rect.center;
      center =
          origin +
          Offset(
            (center.dx - origin.dx) * f.dx,
            (center.dy - origin.dy) * f.dy,
          );
      // A capsule that carries its items shows them at its own presence,
      // swell and blur alone.
      if (capsule.carries) {
        scale = f.dy;
        presence = q.clamp(0.0, 1.0);
        blur = _spec.appearBlur * (1 - q).clamp(0.0, 1.0);
      } else {
        scale *= f.dy;
        presence *= q.clamp(0.0, 1.0);
        blur = math.max(blur, _spec.appearBlur * (1 - q));
      }
    }
    return BarItemFrame(
      id,
      center: center,
      size: _items.laidOut(id)!.size,
      drawn: _items.item(id).rect.size,
      scale: math.max(0, scale),
      presence: presence,
      blur: blur,
      leaving: leaving,
    );
  }

  /// The frame of the item [id], or null when it is not in the bar.
  BarItemFrame? itemFrame(Object id) =>
      _items.contains(id) ? _frameOf(id) : null;

  /// The frame of the capsule [id], or null when it is not in the bar.
  BarCapsuleFrame? capsuleFrame(Object id) {
    for (final c in _all) {
      if (c.id == id) return _capsuleFrame(c);
    }
    return null;
  }
}
