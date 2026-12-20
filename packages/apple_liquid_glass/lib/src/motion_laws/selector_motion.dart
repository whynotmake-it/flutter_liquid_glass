import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/segmented_metrics.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_interaction.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/lens_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/lens_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/lens_values.dart';
import 'package:apple_liquid_glass/src/motion_laws/segment_highlight_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_bar_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/touch_glow.dart';
import 'package:flutter/animation.dart' show Curve;
import 'package:flutter/foundation.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassSegmentedMetrics;

/// The UIKit control whose motion and geometry a selector takes.
///
/// Measured on a device and the simulator (segmented-control passport,
/// "Spec"; tab-bar passport, "Spec - geometry and look").
///
/// See also:
///
///  * [SelectorLayout], how each control lays out its items.
///  * [SelectorMotion], the motion of the selector that takes one.
enum GlassSelectorMotion() {
  /// `UISegmentedControl`: a track 32 points tall with a lens inset 2 points in
  /// it.
  ///
  /// A touch dims the label of a segment that is not selected, a drag lifts the
  /// lens into glass and carries it, and a release outside 70 points of the
  /// control selects nothing.
  segmented,

  /// `UITabBar`: a bar 62 points tall with a lens 54 points tall, or 44 and 36
  /// where it lays out wide ([GlassTabBarMetrics]).
  ///
  /// The bar swells and drifts under the finger and a glow follows it, and
  /// inside the lens every item shows its selected look.
  tabBar,
}

/// How a selector lays out its items: as a segmented control
/// ([SegmentedSelectorLayout]) or as a tab bar ([TabBarSelectorLayout]),
/// each with what only it reads.
///
/// See also:
///
///  * [SelectorGeometry], what a layout answers.
///  * [GlassSelectorMotion], the control a layout is for.
@immutable
sealed class const SelectorLayout() {
  /// The height of the control.
  double get height;

  /// The width items of the given natural widths claim without a bound.
  double natural(List<double> items);

  /// Lays out items of the given natural widths in a box at most
  /// [maxWidth] wide (infinity when unbounded), whose size is [constrain]
  /// of the size the control asks for.
  SelectorGeometry geometry(
    double maxWidth,
    Size Function(Size) constrain,
    List<double> items,
  );
}

/// A segmented control's layout: a [fixed] width keeps a segment at that
/// width; with [proportional] the rest is shared by what each item claims.
///
/// A raw selector given one lays out, moves and reads to accessibility as
/// `GlassSegmentedControl` does: a track the lens rests inset in, a touch
/// that dims the segment under it, a release past 70 points that selects
/// nothing, and items that are buttons in a group of one choice.
final class const SegmentedSelectorLayout({
  /// Each segment's width in points, or null in a slot to share the room
  /// with the others (UIKit `setWidth(_:forSegmentAt:)`); null for none
  /// fixed.
  final List<double?>? fixed,

  /// Whether segments without a fixed width share the rest by what they
  /// claim rather than equally (UIKit
  /// `apportionsSegmentWidthsByContent`).
  final bool proportional = false,

  /// The control's geometry: a look of another size gives its own, and the
  /// lens rests and lifts by it.
  final GlassSegmentedMetrics metrics = GlassSegmentedMetrics.ios,

  /// Whether the segments act rather than stay selected (UIKit
  /// `isMomentary`): a touch on a segment calls at its down as the selector
  /// receives it, at contact outside a scroll view and once the scroll view
  /// lets the touch through inside one, so a touch a scroll takes calls
  /// nothing and a call is never followed by a scroll.
  ///
  /// The lens then flashes on the segment: it fades in as it grows from 0.88
  /// of its size over 0.167 s and leaves in one frame 0.2 s after the down,
  /// whatever the finger does; the release does nothing more and the labels
  /// do not dim. Space, Enter and an accessibility tap flash the focused
  /// segment as a touch does, and the arrow keys only move the focus. The
  /// selector shows no selection: its `selectedIndex` stays null.
  ///
  /// Measured on the iOS 27.2 simulator: the call at the down, the lens's
  /// alpha and scale at 0, 67 and 167 ms and its 0.2 s (segmented API
  /// passport, "Taps, events and isMomentary"). Fitted to those samples: one
  /// ease-out quadratic for both (NEAR). Not measured: the keys.
  final bool momentary = false,
}) extends SelectorLayout {
  /// The layout of a segmented control.
  this;

  @override
  bool operator ==(Object other) =>
      other is SegmentedSelectorLayout &&
      listEquals(other.fixed, fixed) &&
      other.proportional == proportional &&
      other.metrics == metrics &&
      other.momentary == momentary;

  @override
  int get hashCode => Object.hash(
    fixed == null ? null : Object.hashAll(fixed!),
    proportional,
    metrics,
    momentary,
  );

  @override
  String toString() =>
      'SegmentedSelectorLayout(fixed: $fixed, proportional: $proportional, '
      'metrics: $metrics, momentary: $momentary)';

  @override
  double get height => metrics.height;

  @override
  double natural(List<double> items) {
    var total = 0.0;
    for (var i = 0; i < items.length; i++) {
      total += SelectorGeometry._fixed(fixed, i) ?? metrics.claim(items[i]);
    }
    return total;
  }

  @override
  SelectorGeometry geometry(
    double maxWidth,
    Size Function(Size) constrain,
    List<double> items,
  ) {
    final width = maxWidth < double.infinity ? maxWidth : natural(items);
    final size = constrain(Size(width, height));
    final widths = SelectorGeometry._segmentWidths(
      size.width,
      items,
      fixed,
      metrics,
      proportional: proportional,
    );
    final slots = <Rect>[];
    final lenses = <LensSlot>[];
    var left = 0.0;
    for (final w in widths) {
      slots.add(Rect.fromLTWH(left, 0, w, size.height));
      lenses.add(
        LensSlot(center: left + w / 2, width: w - 2 * metrics.inset),
      );
      left += w;
    }
    return SelectorGeometry._(
      size: size,
      slots: slots,
      lenses: lenses,
      lensHeight: metrics.lensHeight,
    );
  }
}

/// A tab bar's layout by [metrics]: with [spans] its box fills the room
/// while the bar draws in it, centered unless [host] stands it at the
/// leading side, and [host] lays the bar out as a host of other chrome.
///
/// A raw selector given one lays out, moves and reads to accessibility as
/// `GlassTabBar` does: a bar that swells and drifts under the finger, a
/// glow that follows it, a lens that shows every item's selected look, and
/// items that are tabs. Only a selector with this layout takes a
/// `GlassSelectorCollapse`; a bar under one usually spans.
final class const TabBarSelectorLayout({
  /// Whether the box fills the room while the bar draws in it.
  final bool spans = false,

  /// What the bar hosts beside its tabs.
  final TabBarHost host = TabBarHost.none,

  /// The bar's metrics, a phone's compact bar by default.
  final GlassTabBarMetrics metrics = GlassTabBarMetrics.compact,
}) extends SelectorLayout {
  /// The layout of a tab bar by [metrics].
  this;

  @override
  bool operator ==(Object other) =>
      other is TabBarSelectorLayout &&
      other.spans == spans &&
      other.host == host &&
      other.metrics == metrics;

  @override
  int get hashCode => Object.hash(spans, host, metrics);

  @override
  String toString() => 'TabBarSelectorLayout($spans, $host, $metrics)';

  @override
  double get height => metrics.height;

  @override
  double natural(List<double> items) => TabBarLayout.of(
    items,
    available: metrics.unboundWidth,
    metrics: metrics,
  ).width;

  @override
  SelectorGeometry geometry(
    double maxWidth,
    Size Function(Size) constrain,
    List<double> items,
  ) {
    final box = maxWidth < double.infinity ? maxWidth : metrics.unboundWidth;
    final bar = TabBarLayout.of(
      items,
      available: box,
      host: host,
      metrics: metrics,
    );
    final size = constrain(Size(spans ? box : bar.width, height));
    final left = host.besideCircle ? 0.0 : (size.width - bar.width) / 2;
    return SelectorGeometry._(
      size: size,
      lensHeight: metrics.buttonHeight,
      drawn: Rect.fromLTWH(left, 0, bar.width, size.height),
      slots: [
        for (final button in bar.buttons)
          Rect.fromLTWH(
            left + button.center - button.width / 2,
            0,
            button.width,
            size.height,
          ),
      ],
      lenses: [
        for (final button in bar.buttons)
          LensSlot(center: left + button.center, width: button.width),
      ],
    );
  }
}

/// The layout of a selector's row: its size, where each item's slot lies,
/// where the lens rests at each item and where the track or bar is drawn,
/// for a [GlassSelectorMotion] in the room it is given.
///
/// See also:
///
///  * [SelectorLayout], which computes it.
///  * [LensSlot], where the lens rests at an item.
@immutable
final class const SelectorGeometry._({
  /// The size of the control's box.
  required final Size size,

  /// Each item's box, left to right.
  required final List<Rect> slots,

  /// Each item's resting lens along the track, left to right.
  required final List<LensSlot> lenses,

  /// The height of the resting lens.
  required final double lensHeight,

  /// Where a tab bar draws in its box, which may be wider than the bar: one
  /// that spans, or one given a wider box.
  final Rect? drawn,
}) {
  /// Where the control draws its track or bar in its box.
  Rect get bar => drawn ?? Offset.zero & size;

  static double? _fixed(List<double?>? fixed, int i) =>
      fixed == null || i >= fixed.length ? null : fixed[i];

  /// The widths of segments in a control [width] wide: a segment with a
  /// fixed width keeps it and the others share the rest, equally, or with
  /// `proportional` as UIKit apportions them, by what each claims (its item
  /// plus the padding a side, at least the height), each share rounded down
  /// to a point and the remainder left at the trailing end.
  static List<double> _segmentWidths(
    double width,
    List<double> items,
    List<double?>? fixed,
    GlassSegmentedMetrics metrics, {
    required bool proportional,
  }) {
    final count = items.length;
    var room = width;
    var free = 0;
    var claimed = 0.0;
    for (var i = 0; i < count; i++) {
      final set = _fixed(fixed, i);
      if (set != null) {
        room -= set;
      } else {
        free++;
        claimed += metrics.claim(items[i]);
      }
    }
    // Whole points, as UIKit lays segments out: each takes the floor of its
    // share and the last the ceiling. Equal shares carry what a floor
    // dropped to the next segment (362 in three: 120, 121, 121).
    var last = -1;
    for (var i = 0; i < count; i++) {
      if (_fixed(fixed, i) == null) last = i;
    }
    final share = free == 0 ? 0.0 : room / free;
    var carry = 0.0;
    final widths = <double>[];
    for (var i = 0; i < count; i++) {
      final set = _fixed(fixed, i);
      if (set != null) {
        widths.add(set);
        continue;
      }
      final asked = proportional
          ? room / claimed * metrics.claim(items[i])
          : share + carry;
      final w = i == last ? asked.ceilToDouble() : asked.floorToDouble();
      if (!proportional) carry = share - w;
      widths.add(w);
    }
    return widths;
  }
}

/// The motion of a selector: its lens, made at the first layout, its
/// items and bounds through changes of the items, the dimming of a pressed
/// segment and a tab bar's touch glow.
///
/// See also:
///
///  * [LensMotion], its selection lens.
///  * [SegmentHighlightMotion], the dimming of a pressed segment.
///  * [GlassSelectorMotion], which control it moves as.
final class SelectorMotion._({
  /// The control this motion follows.
  required final GlassSelectorMotion kind,
  required int selected,

  /// Whether the item at an index can be selected.
  required final bool Function(int index) isSelectable,

  /// Hears the lens's events: a selection, a lift, a cancelled touch.
  required final void Function(LensEvent event) onEvent,
  super.clock,
}) extends Motion {
  /// Creates a selector motion; the package's selectors build one.
  this : _pending = selected;

  /// The dimming of a pressed segment.
  late final highlight = own(SegmentHighlightMotion());

  /// The glow a finger raises on a tab bar.
  late final glow = own(TouchGlowMotion.tabBar());

  /// The items by key, and the control's bounds, in the selector's box
  /// moved by the anchor.
  late final items = own(LayoutMotion());
  static final Object _bounds = Object();
  Offset _anchor = Offset.zero;
  LensMotion? _lens;

  // The selection the next layout gives the lens: the one it is made at,
  // or the selected item's index among items that changed. Null once the
  // lens holds it.
  int? _pending;
  List<LensSlot> _lenses = const [];

  /// The size of the control at its last layout.
  Size size = Size.zero;

  /// Where the control draws its track or bar at its last layout.
  Rect bar = Rect.zero;

  /// Whether [kind] is the tab bar.
  bool get tabBar => kind == GlassSelectorMotion.tabBar;

  /// The selection lens, or null before the first layout.
  LensMotion? get lens => _lens;

  /// The flex of the whole control: its lens's [LensMotion.chrome], or
  /// [LensMotion.chromeAtRest] without a lens.
  FlexValues get chrome => _lens?.chrome ?? LensMotion.chromeAtRest;

  /// How much a tab bar's lens shows: it fades out over 0.25 s, easing in
  /// and out, when the selection leaves the bar for its prominent tab, and
  /// back when it returns, as UIKit fades its lens. A momentary segmented
  /// control's lens shows only while it flashes
  /// ([SelectorMotionInternal.flash]).
  ///
  /// Measured on the iOS 27.2 simulator (tab-bar passport, "Hiding, tabs,
  /// prominence and badges").
  double get lensShown => _lensShown.valueAt(now).clamp(0.0, 1.0);
  late final _lensShown = own(MotionValue<double>(1));
  static const _lensFade = TimingCurve(duration: 0.25);

  /// How much a momentary segmented control's flashing lens has grown
  /// ([SelectorMotionInternal.flash]): 1 once it has, and for every other
  /// selector.
  double get lensScale => _lensScale.valueAt(now);
  late final _lensScale = own(MotionValue<double>(1));

  // A momentary flash's appear, fitted to the samples of [lensShown] and
  // [lensScale] at 0, 67 and 167 ms (segmented API passport, "Taps, events
  // and isMomentary"), and how long after the down the lens is gone.
  static const _flashAppear = TimingCurve(
    duration: 0.167,
    curve: _EaseOutQuadratic(),
  );
  static const _flashGone = TimingCurve(duration: 0);
  static const double _flashFrom = 0.88;
  static const double _flashFor = 0.2;

  /// The lens shows or goes at time [t]: over [_lensFade] when [animated].
  void showLens(double t, {required bool shown, required bool animated}) {
    advance(t);
    final target = shown ? 1.0 : 0.0;
    if (_lensShown.target == target) return;
    if (animated) {
      _lensShown.animate(t, target, animation: _lensFade);
    } else {
      _lensShown.snap(t, target);
    }
  }

  /// The item the selector shows selected.
  int get selected => _pending ?? _lens!.selected;

  /// Selects an item of those laid out next, without travel: where the
  /// selected item went in a change of the items.
  set selected(int index) => _pending = index;

  /// Whether a finger is carrying the lens.
  bool get isDragging => _lens?.isDragging ?? false;

  /// The slot under [x] along the track, or -1 before the first layout.
  int slotAt(double x) => _lens?.slotAt(x) ?? -1;

  /// Where [key] is drawn in the selector's box and its opacity, or null
  /// once it is gone.
  (Rect, double)? drawn(Object key) {
    if (!items.contains(key)) return null;
    final item = items.item(key);
    return (item.rect.shift(-_anchor), item.pose.opacity);
  }

  /// Where the bounds are drawn while they move to a new size, or null at
  /// rest.
  Rect? get movingBounds => items.contains(_bounds) && !items.itemRests(_bounds)
      ? items.item(_bounds).rect.shift(-_anchor)
      : null;

  void _release(double t) {
    highlight.release(t);
    glow.pointerUp(t);
  }

  void _layout(
    double t,
    SelectorGeometry geometry,
    Map<Object, Rect> rects, {
    required Offset shift,
    required bool mirrored,
    MotionAnimation? animation,
  }) {
    final before = size;
    _anchor += shift;
    items.planner = tabBar
        ? _TabChangePlanner(_bounds, mirrored: mirrored)
        : _SegmentChangePlanner(_bounds, mirrored: mirrored);
    final change = items.layout(
      t,
      {
        for (final MapEntry(:key, :value) in rects.entries)
          key: value.shift(_anchor),
        _bounds: geometry.bar.shift(_anchor),
      },
      animation: animation,
    );
    final changed =
        !listEquals(geometry.lenses, _lenses) ||
        geometry.size != size ||
        geometry.lensHeight != _lens?.height;
    if (tabBar && geometry.bar.size != bar.size) {
      glow.flex = FlexSpec.forSize(geometry.bar.size);
    }
    size = geometry.size;
    bar = geometry.bar;
    _lenses = geometry.lenses;
    final pending = _pending;
    _pending = null;
    final lens = _lens;
    if (lens == null) {
      final created = LensMotionInternal.create(
        tuning: switch (kind) {
          GlassSelectorMotion.segmented => LensTuning.segmented,
          GlassSelectorMotion.tabBar => LensTuning.tabBar,
        },
        slots: geometry.lenses,
        selected: pending!,
        height: geometry.lensHeight,
        chromeSize: geometry.bar.size,
        onEvent: onEvent,
      );
      created.isSelectable = isSelectable;
      _lens = own(created);
    } else if (changed || pending != null) {
      lens.height = geometry.lensHeight;
      lens.reslot(
        t,
        geometry.lenses,
        pending ?? lens.selected,
        animation: switch (change?.animation) {
          null => animation,
          _ when tabBar => _TabChangePlanner.slots,
          _ when _SegmentChangePlanner.inserts(change!) =>
            _SegmentChangePlanner.curve,
          _ => animation,
        },
        shift: mirrored
            ? shift.dx + geometry.size.width - before.width
            : -shift.dx,
      );
      lens.chromeSize = geometry.bar.size;
    }
  }
}

/// Package-internal members of [SelectorMotion].
@internal
extension SelectorMotionInternal on SelectorMotion {
  /// A motion for [kind], with [selected] chosen at its first layout.
  ///
  /// [isSelectable] says whether an item can take the selection and [onEvent]
  /// hears what the lens decides.
  static SelectorMotion create({
    required GlassSelectorMotion kind,
    required int selected,
    required bool Function(int index) isSelectable,
    required void Function(LensEvent event) onEvent,
    MotionClock? clock,
  }) => SelectorMotion._(
    kind: kind,
    selected: selected,
    isSelectable: isSelectable,
    onEvent: onEvent,
    clock: clock,
  );

  /// Lays the items out at [rects] in the selector's box at time [t], on
  /// [animation] when it is not null; [shift] is how far the box moved in
  /// its parents in this layout, which the items and the lens keep their
  /// place on screen through.
  void layout(
    double t,
    SelectorGeometry geometry,
    Map<Object, Rect> rects, {
    required Offset shift,
    required bool mirrored,
    MotionAnimation? animation,
  }) => _layout(
    t,
    geometry,
    rects,
    shift: shift,
    mirrored: mirrored,
    animation: animation,
  );

  /// Selects the item at [index] with travel at [t]; [notify] says whether the
  /// app hears it.
  void choose(double t, int index, {bool notify = true}) {
    final lens = _lens;
    if (lens == null) {
      _pending = index;
      return;
    }
    _pending = null;
    lens.select(t, index, notify: notify);
  }

  /// Puts the lens at [index] at [t] without travel.
  void place(double t, int index) {
    final lens = _lens;
    if (lens == null) {
      _pending = index;
      return;
    }
    _pending = null;
    lens.place(t, index);
  }

  /// A momentary segmented control's lens flashes on [index] at [t]: it
  /// stands there at once, fades in as it grows from 0.88 of its size over
  /// 0.167 s on one ease-out quadratic, and is gone in one frame 0.2 s after
  /// [t], whatever comes in between; a new flash starts over.
  ///
  /// Measured on the iOS 27.2 simulator: the alpha and scale at 0, 67 and
  /// 167 ms and the 0.2 s (segmented API passport, "Taps, events and
  /// isMomentary"). Fitted to those samples: the curve, 0.64 of the way at
  /// 67 ms against the alpha's 0.64 and the scale's 0.67 (NEAR).
  void flash(double t, int index) {
    place(t, index);
    _lensShown.snap(t, 0);
    _lensShown.animate(t, 1, animation: SelectorMotion._flashAppear);
    _lensShown.animate(
      t,
      0,
      animation: SelectorMotion._flashGone,
      delay: SelectorMotion._flashFor,
    );
    _lensScale.snap(t, SelectorMotion._flashFrom);
    _lensScale.animate(t, 1, animation: SelectorMotion._flashAppear);
  }

  /// A finger went down at [x] along the track, at [position] in the box;
  /// [glows] lets a tab bar raise its glow.
  void down(double t, double x, Offset position, {required bool glows}) {
    final lens = _lens;
    if (lens == null) return;
    lens.pointerDown(t, x, y: position.dy);
    if (glows && tabBar) glow.pointerDown(t, position);
  }

  /// A finger that slid off a minimized bar's circle takes the lens.
  void drag(double t, double x, Offset position) {
    _lens?.pointerDrag(t, x, y: position.dy);
    if (tabBar) glow.pointerDown(t, position);
  }

  /// The finger moved to [x] along the track, at [position] in the box.
  void move(double t, double x, Offset position) {
    _lens?.pointerMove(t, x, y: position.dy);
    if (tabBar) glow.pointerMove(t, position);
  }

  /// The finger lifted at [x] along the track.
  void up(double t, double x) {
    _lens?.pointerUp(t, x);
    _release(t);
  }

  /// The touch was taken away.
  void cancel(double t) {
    _lens?.pointerCancel(t);
    _release(t);
  }
}

/// The ease-out quadratic, which Flutter's `Curves.easeOutQuad`, a cubic
/// Bezier, only comes near.
final class const _EaseOutQuadratic() extends Curve {
  @override
  double transformInternal(double t) => 1 - (1 - t) * (1 - t);
}

/// A segmented control's insert or remove as UIKit's
/// `insertSegment(...animated:)` and `removeSegment(at:animated:)` run it: one
/// UIView animation of 0.25 s, easing in and out, moves every segment, the lens
/// and the labels; a new segment starts at its predecessor's trailing edge at
/// its own width and fades in; a removed one fades out while it slides its
/// center onto the new trailing edge of the segment before it, the first one
/// half its width less 5 toward the leading side. Any other change moves on the
/// change's animation; a change outside a transaction jumps. Measured on the
/// iOS 27.2 simulator (segmented-control passport, "Insert, remove and control
/// sizes").
final class const _SegmentChangePlanner(
  final Object _bounds, {

  /// Whether the segments run right to left.
  required final bool mirrored,
}) extends LayoutPlanner {
  static const curve = TimingCurve(duration: 0.25);
  static const _firstInset = 5.0;
  static const _fade = MotionPose(opacity: 0);

  /// Whether [change] inserts or removes a segment.
  static bool inserts(LayoutChange change) =>
      change.entries.values.any((entry) => entry is! LayoutStaying);

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) {
    final animation = change.animation;
    if (animation == null || !inserts(change)) {
      return {
        for (final key in change.entries.keys)
          key: LayoutPlan(animation: animation),
      };
    }
    final kept = [
      for (final MapEntry(:key, :value) in change.entries.entries)
        if (key != _bounds)
          if (value case LayoutStaying(:final from, :final to)) (from, to),
    ];
    double order(Rect rect) => mirrored ? -rect.center.dx : rect.center.dx;
    double trailing(Rect rect) => mirrored ? rect.left : rect.right;
    (Rect, Rect)? previous(Rect rect, Rect Function((Rect, Rect)) side) {
      (Rect, Rect)? best;
      for (final segment in kept) {
        if (order(side(segment)) < order(rect) &&
            (best == null || order(side(segment)) > order(side(best)))) {
          best = segment;
        }
      }
      return best;
    }

    final bounds = switch (change.entries[_bounds]) {
      LayoutStaying(:final from) => from,
      _ => null,
    };
    Rect enter(Rect to) {
      final edge = switch (previous(to, (segment) => segment.$2)) {
        (final from, _) => trailing(from),
        null => mirrored ? bounds?.right ?? to.right : bounds?.left ?? to.left,
      };
      return Rect.fromLTWH(
        mirrored ? edge - to.width : edge,
        to.top,
        to.width,
        to.height,
      );
    }

    Rect leave(Rect from) {
      final center = switch (previous(from, (segment) => segment.$1)) {
        (_, final to) => trailing(to),
        null => mirrored ? from.right - _firstInset : from.left + _firstInset,
      };
      return Rect.fromCenter(
        center: Offset(center, from.center.dy),
        width: from.width,
        height: from.height,
      );
    }

    return {
      for (final MapEntry(:key, :value) in change.entries.entries)
        key: switch (value) {
          LayoutStaying() => const LayoutPlan(animation: curve),
          LayoutEntering(:final to) => LayoutPlan(
            animation: curve,
            origin: enter(to),
            absent: _fade,
          ),
          LayoutLeaving(:final from) => LayoutPlan(
            animation: curve,
            destination: leave(from),
            absent: _fade,
          ),
        },
    };
  }
}

/// A tab bar's change of tabs as UIKit's `setTabs(_:animated:)` runs it: the
/// platter and every tab move on a critically damped 0.3 s spring; a new tab
/// grows out of where the tab before it stood and fades in on the same
/// progress; a removed tab fades out on a critically damped 0.2 s spring while
/// it moves onto the place of the tab after it. A change outside a transaction
/// jumps. Fitted to the iOS 27.2 simulator (tab-bar passport, "Hiding, tabs,
/// prominence and badges").
final class const _TabChangePlanner(
  final Object _bounds, {

  /// Whether the tabs run right to left.
  required final bool mirrored,
}) extends LayoutPlanner {
  static const slots = Spring.response(0.3);
  static const _leave = Spring.response(0.2);
  static const _fade = MotionPose(opacity: 0);

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) {
    if (change.animation == null) {
      return {for (final key in change.entries.keys) key: const LayoutPlan()};
    }
    final kept = [
      for (final MapEntry(:key, :value) in change.entries.entries)
        if (key != _bounds)
          if (value case LayoutStaying(:final from, :final to)) (from, to),
    ];
    double order(Rect rect) => mirrored ? -rect.center.dx : rect.center.dx;
    // Where the tab that now stands before [to] stood.
    Rect? before(Rect to) {
      (Rect, Rect)? best;
      for (final tab in kept) {
        if (order(tab.$2) < order(to) &&
            (best == null || order(tab.$2) > order(best.$2))) {
          best = tab;
        }
      }
      return best?.$1;
    }

    // Where the tab that stood after [from] now stands.
    Rect? after(Rect from) {
      (Rect, Rect)? best;
      for (final tab in kept) {
        if (order(tab.$1) > order(from) &&
            (best == null || order(tab.$1) < order(best.$1))) {
          best = tab;
        }
      }
      return best?.$2;
    }

    return {
      for (final MapEntry(:key, :value) in change.entries.entries)
        key: switch (value) {
          _ when key == _bounds => const LayoutPlan(animation: slots),
          LayoutStaying() => const LayoutPlan(animation: slots),
          LayoutEntering(:final to) => LayoutPlan(
            animation: slots,
            origin: before(to),
            absent: _fade,
          ),
          LayoutLeaving(:final from) => LayoutPlan(
            animation: _leave,
            rectAnimation: const RectAnimation.all(slots),
            destination: after(from),
            absent: _fade,
          ),
        },
    };
  }
}
