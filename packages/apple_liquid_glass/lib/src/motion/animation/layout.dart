import 'dart:ui';

import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/converter.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/pose.dart';
import 'package:apple_liquid_glass/src/motion/animation/rect.dart';
import 'package:apple_liquid_glass/src/motion/animation/rest.dart';
import 'package:apple_liquid_glass/src/motion/animation/value.dart';
import 'package:flutter/foundation.dart';

/// The motion of a keyed layout, pure: feed it layouts at explicit times
/// and read where each item is drawn.
///
/// `MotionLayout` is its screen host; a bar, a list or a test drives it
/// directly. Each item is a rect on an animation per axis (its center,
/// width and height) and a presence from 0 to 1 that takes it from the pose
/// its plan gives it while absent to its own look. [layout] plans every
/// change through [planner]: items that moved head to their new rects,
/// items that arrived enter and items that left stay drawn while they
/// leave, then go. Each item's rect rests within its plan's
/// [LayoutPlan.restDistance] ([MotionRest.length] by default) and its
/// presence within [MotionRest.opacity].
///
/// See also:
///
///  * `MotionLayout`, its host for the children of a widget.
///  * `SliverMotionList`, its host for a lazy list.
///  * [LayoutPlanner], which says how each change animates.
final class LayoutMotion({
  /// Plans each change of layout.
  var LayoutPlanner planner = const LayoutPlanner.flip(),
  super.clock,
}) extends Motion {
  /// Creates a layout motion that plans its changes with [planner], on
  /// [clock] (`MotionClock.instance` when null).
  this;

  final Map<Object, _Slot> _slots = {};
  bool _laidOut = false;

  @override
  String toString() => '${describeIdentity(this)}(planner: $planner)';

  // The items whose leave a host holds: once they leave they stay until the
  // host ends the leave, however long their own takes.
  final Set<Object> _heldLeaves = {};

  // Debug only: ids asked for before they were laid out, checked at the
  // next layout, and every id ever laid out, so that an id that has gone
  // is not taken for one that never was.
  final Set<Object> _debugAsked = {};
  final Set<Object> _debugSeen = {};

  void _debugAsk(Object id) {
    if (!_slots.containsKey(id)) _debugAsked.add(id);
  }

  void _debugCheckAsked() {
    final unknown = _debugAsked.where((id) => !_debugSeen.contains(id));
    for (final id in unknown) {
      final key = _debugSeen
          .whereType<ValueKey<Object?>>()
          .where((key) => key.value == id)
          .firstOrNull;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: FlutterError.fromParts([
            ErrorSummary(
              'LayoutMotion was asked for $id, which it never laid out.',
            ),
            ErrorDescription(
              'A layout knows its items by the ids its host gives them; '
              "MotionLayout's documentation says which ids it gives its "
              'children.',
            ),
            if (key != null)
              ErrorHint('It lays out $key: ask for the key, not its value.')
            else
              ErrorHint('It lays out ${_slots.keys.take(3).join(', ')}.'),
          ]),
          library: 'apple_liquid_glass',
          context: ErrorDescription('while checking a LayoutMotion'),
        ),
      );
    }
    _debugAsked.clear();
  }

  /// The keys of the items drawn, those leaving included.
  Iterable<Object> get ids => _slots.keys;

  /// Whether [id] is drawn.
  bool contains(Object id) => _slots.containsKey(id);

  /// Whether [id] left the layout and is drawn until its leave ends.
  bool isLeaving(Object id) => _slots[id]?.leaving ?? false;

  /// Where layout put [id], or null before its first layout.
  ///
  /// In debug mode an [id] the next [layout] does not have either, and
  /// never had, is reported as an error: `MotionLayout` knows its children
  /// by their keys, not by the values in them.
  Rect? laidOut(Object id) {
    if (kDebugMode) _debugAsk(id);
    return hostLaidOut(id);
  }

  /// Where [id] is drawn now: its animated rect and the pose its presence
  /// gives it; a rect of zero before its first layout.
  ///
  /// An unknown [id] is reported as for [laidOut].
  LayoutItem item(Object id) {
    if (kDebugMode) _debugAsk(id);
    return hostItem(id);
  }

  /// How present [id] is as its animation has it, overshoot included: 0 for
  /// an item that enters or has gone, 1 for one that is there.
  double presence(Object id) => _slots[id]?.presence.valueAt(now) ?? 0;

  /// Whether [id]'s presence rests where it heads, within
  /// [MotionRest.opacity].
  bool presenceRests(Object id) {
    final presence = _slots[id]?.presence;
    return presence == null || presence.settledAt(now);
  }

  /// Moves [id]'s drawn frame to [rect] at [t]: with [snap] it rests there
  /// for the next [layout] to move on, otherwise it keeps its target and
  /// springs back with its current velocity.
  void placeItem(double t, Object id, Rect rect, {bool snap = false}) {
    advance(t);
    final slot = _slots[id];
    if (slot == null || slot.leaving) return;
    if (snap) {
      slot.frame.snap(t, rect);
    } else {
      slot.frame.setPresentation(
        t,
        rect,
        velocity: slot.frame.velocityAt(t),
      );
    }
    changed();
  }

  /// Moves [id] by [offset] at [t], where layout put it and its whole course
  /// with it ([MotionRect.shift]), keeping its velocity and the time its
  /// motion has left: for an item whose place follows something that moves
  /// frame after frame, as a field kept above the keyboard. An item that left
  /// goes on leaving from there.
  void shiftItem(double t, Object id, Offset offset) {
    advance(t);
    final slot = _slots[id];
    if (slot == null || offset == Offset.zero) return;
    final at = slot.frame.valueAt(t);
    slot.frame.shift(at, at.shift(offset));
    slot.model = slot.model?.shift(offset);
    changed();
  }

  /// Draws [id] at [rect] from [t] until [releaseItem], whatever the layouts in
  /// between do: they move where it belongs, not where it is drawn, as a row
  /// held under a finger while the rows around it make room.
  ///
  /// Call it again to move the held item.
  void holdItem(double t, Object id, Rect rect) {
    advance(t);
    final slot = _slots[id];
    if (slot == null || slot.leaving) return;
    slot.held = true;
    slot.frame.snap(t, rect);
    changed();
  }

  /// Whether [id] is held by [holdItem].
  bool isHeld(Object id) => _slots[id]?.held ?? false;

  /// Lets go of [id] at [t]: it moves from where it is drawn to where the
  /// layout put it on [animation], or jumps there when [animation] is null.
  void releaseItem(double t, Object id, {MotionAnimation? animation}) {
    advance(t);
    final slot = _slots[id];
    if (slot == null || !slot.held) return;
    slot.held = false;
    final to = slot.model;
    if (to != null) {
      if (animation == null) {
        slot.frame.snap(t, to);
      } else {
        slot.frame.retarget(t, to, animation: RectAnimation.all(animation));
      }
    }
    changed();
  }

  /// Drops [id] at once, without a leave: for a host whose item went out
  /// of view, as a lazy list's row scrolls away.
  void forget(Object id) {
    if (!_slots.containsKey(id)) return;
    _drop(id);
    changed();
  }

  /// Whether [id] rests where it is drawn.
  bool itemRests(Object id) {
    final slot = _slots[id];
    if (slot == null) return true;
    return slot.frame.settledAt(now) && slot.presence.settledAt(now);
  }

  /// The union of the rects where the items that do not leave are drawn.
  Rect get bounds {
    Rect? union;
    for (final slot in _slots.values) {
      if (slot.leaving) continue;
      final rect = slot.frame.valueAt(now);
      union = union == null ? rect : union.expandToInclude(rect);
    }
    return union ?? Rect.zero;
  }

  /// Shows the items at [rects], by key, from time [t], and returns the
  /// change it planned, or null when nothing changed.
  ///
  /// The change moves on [animation] unless [planner]
  /// has an animation of its own; with neither it jumps, except that an
  /// item in flight keeps its course, moved by its change of layout. An
  /// immediate [animation], such as `withoutAnimation`'s, makes every item
  /// jump whatever the planner's; the first layout puts every item in
  /// place. An item missing
  /// from [rects] leaves on its plan, or goes at once when the change jumps
  /// or it was never laid out; one that comes back while it leaves enters
  /// again from where it is drawn. With [arrived], an entering item not in
  /// it came into view, not into the data, and is put in place at once.
  /// Under Reduce Motion an item enters and leaves with its absent pose's
  /// opacity alone. With a [delay] in seconds every item that moves keeps
  /// its course that long first, on top of its plan's own delay.
  LayoutChange? layout(
    double t,
    Map<Object, Rect> rects, {
    MotionAnimation? animation,
    Set<Object>? arrived,
    double delay = 0,
  }) {
    final change = _layout(
      t,
      rects,
      animation: animation,
      arrived: arrived,
      delay: delay,
    );
    if (kDebugMode) _debugCheckAsked();
    return change;
  }

  LayoutChange? _layout(
    double t,
    Map<Object, Rect> rects, {
    required MotionAnimation? animation,
    required Set<Object>? arrived,
    required double delay,
  }) {
    advance(t);
    final jumps = _jumps(animation);
    final carry = animation == null && !jumps;
    final moving = _movingOn(animation);
    _laidOut = true;
    final entries = <Object, LayoutEntry>{};
    var changed = false;
    for (final MapEntry(key: id, value: to) in rects.entries) {
      final slot = _slots[id];
      if (slot == null) {
        entries[id] = LayoutEntering(to: to);
        changed = true;
        continue;
      }
      final returning = slot.leaving || slot.presence.target != 1;
      if (returning || slot.model != to) changed = true;
      final shown = slot.frame.valueAt(t);
      entries[id] = returning
          ? LayoutEntering(to: to, shown: shown)
          : LayoutStaying(from: slot.model!, to: to, shown: shown);
    }
    for (final MapEntry(key: id, value: slot) in _slots.entries.toList()) {
      if (rects.containsKey(id)) continue;
      if (slot.leaving && !jumps) continue;
      changed = true;
      if (!_keepsLeaving(slot, moving)) {
        _drop(id);
        continue;
      }
      entries[id] = LayoutLeaving(
        from: slot.model!,
        shown: slot.frame.valueAt(t),
      );
    }
    if (!changed) return null;
    final change = LayoutChange(time: t, entries: entries, animation: moving);
    final plans = planner.plan(change);
    for (final MapEntry(key: id, value: entry) in entries.entries) {
      final scrolledIn =
          arrived != null && entry is LayoutEntering && !arrived.contains(id);
      final plan = scrolledIn
          ? const LayoutPlan()
          : plans[id] ?? LayoutPlan(animation: moving);
      _place(id, entry, plan, t, jumps: jumps, carry: carry, wait: delay);
    }
    return change;
  }

  bool _jumps(MotionAnimation? animation) =>
      !_laidOut ||
      (animation?.resolve(reduceMotion: traits.reduceMotion).isImmediate ??
          false);

  MotionAnimation? _movingOn(MotionAnimation? animation) =>
      _jumps(animation) ? null : planner.animation ?? animation;

  static bool _keepsLeaving(_Slot slot, MotionAnimation? moving) =>
      moving != null && slot.model != null;

  void _place(
    Object id,
    LayoutEntry entry,
    LayoutPlan plan,
    double t, {
    required bool jumps,
    required bool carry,
    required double wait,
  }) {
    final animation = jumps ? null : plan.animation;
    final moves = animation != null;
    final delay = plan.delay + wait;
    void frameTo(_Slot slot, Rect to) => slot.frame.retarget(
      t,
      to,
      animation: plan.rectAnimation ?? RectAnimation.all(animation!),
      delay: delay,
    );
    void presenceTo(_Slot slot, double presence) => slot.presence.animate(
      t,
      presence,
      animation: animation!,
      delay: delay,
    );
    switch (entry) {
      case LayoutEntering(:final to):
        final existing = _slots[id];
        final slot = existing ?? _own(id, plan.origin ?? to);
        slot.leaving = false;
        slot.restDistance = plan.restDistance;
        slot.model = to;
        slot.absent = plan.absent.wornUnder(traits);
        slot.mask = moves ? plan.mask : null;
        if (!moves) {
          slot.frame.snap(t, to);
          slot.presence.snap(t, 1);
          return;
        }
        if (existing == null) {
          slot.presence.snap(t, 0);
        }
        if (existing != null || plan.origin != null) frameTo(slot, to);
        presenceTo(slot, 1);
      case LayoutStaying(:final from, :final to):
        final slot = _slots[id]!;
        slot.restDistance = plan.restDistance;
        if (!moves) slot.mask = null;
        if (from == to) return;
        slot.model = to;
        if (slot.held) return;
        if (moves) {
          frameTo(slot, to);
        } else if (!carry || slot.frame.settledAt(t)) {
          slot.frame.snap(t, to);
        } else {
          slot.frame.shift(from, to);
        }
      case LayoutLeaving():
        final slot = _slots[id]!;
        slot.leaving = true;
        slot.restDistance = plan.restDistance;
        slot.absent = plan.absent.wornUnder(traits);
        slot.mask = moves ? plan.mask : null;
        final destination = plan.destination;
        if (!moves) {
          slot.presence.snap(t, 0);
        } else {
          if (destination != null) frameTo(slot, destination);
          presenceTo(slot, 0);
        }
    }
  }

  _Slot _own(Object id, Rect rect) {
    final slot = _Slot(rect);
    own(slot.frame);
    own(slot.presence);
    _slots[id] = slot;
    if (kDebugMode) _debugSeen.add(id);
    return slot;
  }

  void _endHeldLeave(Object id) {
    if (!(_slots[id]?.leaving ?? false)) return;
    _drop(id);
    changed();
  }

  void _drop(Object id) {
    final slot = _slots.remove(id);
    if (slot == null) return;
    disown(slot.frame);
    disown(slot.presence);
  }

  @override
  void didAdvance(double t) {
    final gone = [
      for (final MapEntry(:key, :value) in _slots.entries)
        if (value.leaving &&
            !_heldLeaves.contains(key) &&
            value.presence.target == 0 &&
            value.presence.settledAt(t) &&
            value.frame.settledAt(t))
          key,
    ];
    gone.forEach(_drop);
  }
}

final class _Slot(Rect rect) {
  this {
    frame = MotionRect(
      rect,
      restDistance: () => restDistance?.call() ?? MotionRest.length,
    );
  }

  late final MotionRect frame;
  final MotionValue<double> presence = MotionValue<double>(
    1,
    converter: MotionConverter.opacity,
  );
  MotionPose absent = MotionPose.identity;
  Rect? mask;
  Rect? model;
  ValueGetter<double>? restDistance;
  bool leaving = false;
  bool held = false;
}

/// What a layout host asks its motion: whether an item that left stays
/// drawn while it leaves, and [LayoutMotion.laidOut] and
/// [LayoutMotion.item] without the debug check.
@internal
extension LayoutMotionHosting on LayoutMotion {
  /// Whether a layout given [animation] that leaves [id] out keeps it
  /// drawn while it leaves, as [layout] decides.
  bool keepsLeaving(Object id, MotionAnimation? animation) {
    final slot = _slots[id];
    return slot != null &&
        LayoutMotion._keepsLeaving(slot, _movingOn(animation));
  }

  /// [laidOut] without the check, for a host that asks about children its
  /// layouts may leave out, such as rows scrolled out of a sliver.
  Rect? hostLaidOut(Object id) => _slots[id]?.model;

  /// Whether [id], once it leaves, stays until its host ends the leave
  /// rather than when its own leave ends: from [holds] true until false.
  /// Ended while [id] leaves, it goes at once. A change that jumps still
  /// takes it out at once.
  void holdLeave(Object id, {required bool holds}) {
    if (holds) {
      _heldLeaves.add(id);
    } else if (_heldLeaves.remove(id)) {
      _endHeldLeave(id);
    }
  }

  /// [item] without the check, as [hostLaidOut].
  LayoutItem hostItem(Object id) {
    final slot = _slots[id];
    if (slot == null) return const LayoutItem(rect: Rect.zero);
    final rect = slot.frame.valueAt(now);
    final mask = slot.mask != null && !slot.frame.settledAt(now)
        ? slot.mask
        : null;
    final absent = slot.absent;
    final p = absent.isIdentity
        ? 1.0
        : slot.presence.valueAt(now).clamp(0.0, 1.0);
    if (p == 1) return LayoutItem(rect: rect, mask: mask);
    return LayoutItem(
      rect: rect,
      pose: MotionPose.lerp(absent, MotionPose.identity, p)!,
      mask: mask,
    );
  }
}

/// Plans how a change of layout animates.
///
/// A planner is pure.
///
/// See also:
///
///  * [LayoutMotion], which asks it about every change.
///  * [LayoutChange], what it is asked about.
///  * [LayoutPlan], what it answers for an item.
abstract class const LayoutPlanner() {
  /// Creates a planner.
  this;

  /// Moves each item from where it was drawn to where layout puts it, an
  /// entering item from the pose [insert] and a leaving one into the pose
  /// [remove] (fading in and out by default, as SwiftUI does), on
  /// [animation] or on the change's when [animation] is null.
  const factory LayoutPlanner.flip({
    MotionAnimation? animation,
    MotionPose insert,
    MotionPose remove,
  }) = _FlipPlanner;

  /// The animation every change moves on, or null to move on the change's
  /// own (a transaction's).
  MotionAnimation? get animation => null;

  /// The plan of each item of [change], by key.
  ///
  /// An item without a plan moves on the change's animation and wears no
  /// pose while absent.
  Map<Object, LayoutPlan> plan(LayoutChange change);
}

final class const _FlipPlanner({
  @override final MotionAnimation? animation,
  final MotionPose insert = _fade,
  final MotionPose remove = _fade,
}) extends LayoutPlanner {
  static const _fade = MotionPose(opacity: 0);

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) => {
    for (final MapEntry(:key, :value) in change.entries.entries)
      key: LayoutPlan(
        animation: change.animation,
        absent: switch (value) {
          LayoutEntering() => insert,
          LayoutLeaving() => remove,
          LayoutStaying() => MotionPose.identity,
        },
      ),
  };

  @override
  String toString() =>
      'LayoutPlanner.flip(animation: $animation, insert: $insert, '
      'remove: $remove)';
}

/// One item of a [LayoutChange]: it arrived ([LayoutEntering]), stayed
/// ([LayoutStaying]) or left ([LayoutLeaving]).
///
/// See also:
///
///  * [LayoutChange], which lists the entries of one layout.
///  * [LayoutPlanner], which plans each of them.
@immutable
sealed class const LayoutEntry();

/// An item that arrived in a change, or came back while it left.
///
/// See also:
///
///  * [LayoutStaying], an item that stayed.
///  * [LayoutLeaving], an item that left.
final class const LayoutEntering({
  /// Where layout puts the item now.
  required final Rect to,

  /// Where an item coming back was drawn when the change came, or null for
  /// one that arrived fresh: what a planner pairing items by where they
  /// show reads.
  final Rect? shown,
}) extends LayoutEntry {
  /// Describes an item that arrived.
  this;
}

/// An item that was there before and is still there.
///
/// See also:
///
///  * [LayoutEntering], an item that arrived.
///  * [LayoutLeaving], an item that left.
final class const LayoutStaying({
  /// Where layout put the item before.
  required final Rect from,

  /// Where layout puts the item now.
  required final Rect to,

  /// Where the item was drawn when the change came.
  required final Rect shown,
}) extends LayoutEntry {
  /// Describes an item that stayed.
  this;
}

/// An item that left in a change.
///
/// See also:
///
///  * [LayoutEntering], an item that arrived.
///  * [LayoutStaying], an item that stayed.
final class const LayoutLeaving({
  /// Where layout put the item before.
  required final Rect from,

  /// Where the item was drawn when the change came.
  required final Rect shown,
}) extends LayoutEntry {
  /// Describes an item that left.
  this;
}

/// What one layout did to the items of a [LayoutMotion].
///
/// See also:
///
///  * [LayoutEntry], one item of it.
///  * [LayoutPlanner.plan], which reads it.
@immutable
final class const LayoutChange({
  /// The time of the change, in seconds.
  required final double time,

  /// Every item laid out, by key, and the items that left: an item whose
  /// rect did not change stays with [LayoutStaying.from] equal to its
  /// [LayoutStaying.to] and keeps its course.
  required final Map<Object, LayoutEntry> entries,

  /// The animation of the change (the planner's or a transaction's), or
  /// null when it jumps.
  final MotionAnimation? animation,
}) {
  /// Describes a change of layout.
  this;
}

/// How one item of a change animates.
///
/// See also:
///
///  * [LayoutPlanner], which makes the plans.
///  * [MotionPose], what an absent item wears.
@immutable
final class const LayoutPlan({
  /// The animation of the presence and, without [rectAnimation], of the
  /// rect: a spring, or a curve as a UIView animation of a duration moves
  /// its layers; null jumps.
  final MotionAnimation? animation,

  /// The animations of the rect's center, width and height, when they
  /// differ from [animation]; the item jumps without [animation] all the
  /// same.
  final RectAnimation? rectAnimation,

  /// Seconds the item keeps its course before it moves.
  final double delay = 0,

  /// Where an entering item starts, instead of where layout puts it.
  final Rect? origin,

  /// Where a leaving item goes while it leaves, instead of staying where
  /// it was laid out.
  final Rect? destination,

  /// The pose the item wears while absent: an entering item starts in it
  /// and a leaving one ends in it.
  final MotionPose absent = MotionPose.identity,

  /// The distance, in logical pixels, within which the item's rect rests,
  /// asked each time rest is; [MotionRest.length] when it is null. A leaving
  /// item goes once its presence and its rect both rest, so a finer
  /// [restDistance] keeps an item that shrinks into a [destination] drawn
  /// until it lands.
  final ValueGetter<double>? restDistance,

  /// Where, in the layout's rects, an entering or leaving item shows until
  /// it rests: what lies outside is hidden, as UIKit's hiding mask reveals
  /// rows sliding out from under a row; null shows it all.
  final Rect? mask,
}) {
  /// Describes how an item animates.
  this;
}

/// Where an item of a [LayoutMotion] is drawn: the rect its animations have
/// in the layout's coordinates, and the pose its presence gives it.
///
/// See also:
///
///  * [LayoutMotion.item], which answers one.
///  * [MotionPose], the look it carries.
@immutable
final class const LayoutItem({
  /// Where the item's animations have it, size included.
  required final Rect rect,

  /// The pose the item wears on [rect], about its center; its
  /// `offsetFraction` is of the box that wears it.
  final MotionPose pose = MotionPose.identity,

  /// Where the item shows, in the layout's coordinates, while its plan's
  /// [LayoutPlan.mask] hides the rest; null shows it all.
  final Rect? mask,
}) {
  /// Describes where an item is drawn.
  this;

  @override
  bool operator ==(Object other) =>
      other is LayoutItem &&
      other.rect == rect &&
      other.pose == pose &&
      other.mask == mask;

  @override
  int get hashCode => Object.hash(rect, pose, mask);

  @override
  String toString() => 'LayoutItem(rect: $rect, pose: $pose, mask: $mask)';
}
