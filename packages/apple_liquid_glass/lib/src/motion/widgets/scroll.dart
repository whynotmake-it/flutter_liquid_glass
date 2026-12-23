import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// What a scroll view's content is doing.
///
/// UIKit: a `UIScrollView`'s `isTracking`, `isDecelerating` and
/// `setContentOffset(_:animated:)`. SwiftUI: `ScrollPhase`. Flutter: the
/// scroll activity behind `ScrollPosition`.
enum MotionScrollPhase() {
  /// At rest.
  idle,

  /// A finger drags the content, or holds it after a drag.
  dragging,

  /// The content glides on after a finger let go of it.
  decelerating,

  /// The app moves the content: `animateTo`, `jumpTo`, a scroll to the top.
  programmatic;

  /// Whether the user moves the content: a finger drags it or it glides on
  /// after one let go.
  bool get byUser => this == dragging || this == decelerating;
}

/// One scroll view as a motion: its metrics and phase as signals written
/// as its notifications arrive, so a selection over it (a large title's
/// fade, a bar that minimizes, an edge effect) follows the content without
/// a listener of its own.
///
/// UIKit: a `UIScrollView`'s delegate (`scrollViewDidScroll`).
/// SwiftUI: `onScrollGeometryChange` with `onScrollPhaseChange`. Flutter: a
/// `NotificationListener<ScrollNotification>` over a `ScrollController`.
///
/// Give [handle] to a `NotificationListener<Notification>` above the scroll
/// view. It takes the scroll notifications [predicate] accepts, depth 0 by
/// default, so the inner scroll of a nested scroll view goes unheard unless
/// the predicate selects it. A scroll view dispatches its notifications as
/// its offset changes, so [metrics] is current in the frame the content
/// moved in; it is null until the scroll view has laid out and reported
/// once, and its extents are those of the last layout. A selection over
/// the scroll recomputes once per frame: a render listener hears it before
/// that frame paints, even when the notification came during layout.
///
/// Its [phase] tells a scroll's story the same way on every physics:
///
/// - A finger that lets go toward an end the content already touches flings
///   it into that end: bouncing physics glide it back into the end, and
///   under clamping physics, which give such a release no glide, it reads
///   for a frame as a glide into the end it stands at
///   ([MotionScrollPhase.decelerating], [glideTarget] at that end).
/// - A glide or an app's scroll that starts and ends between two frames, as
///   `jumpTo` does, holds its phase until a frame has heard it and goes idle
///   in the next.
/// - A glide turns back inside the content's range only toward where it
///   comes to rest, as a snap does, so a step back away from [glideTarget]
///   while the content glides is the app's scroll (an `animateTo`, which
///   takes over a glide without a notification of its own) and reads as
///   [MotionScrollPhase.programmatic]. A glide that has been past an end
///   springs back as it will, and an app's scroll that runs the way the
///   content glides reads as the glide.
///
/// See also:
///
///  * `MotionSignal`, which its metrics and phase are.
///  * `MotionSelection`, which derives a look from them.
///  * [NotificationListener], which hands it the notifications.
final class MotionScroll({
  /// Which scroll notifications the motion follows.
  final ScrollNotificationPredicate predicate =
      defaultScrollNotificationPredicate,
  super.clock,
}) extends Motion {
  /// Creates the motion of the scroll view whose notifications [predicate]
  /// accepts.
  this;

  late final MotionSignal<ScrollMetrics?> _metrics = own(MotionSignal(null));
  late final MotionSignal<MotionScrollPhase> _phase = own(
    MotionSignal(MotionScrollPhase.idle),
  );
  ScrollPosition? _position;
  double? _glideTarget;
  ({double pixels, double t})? _glideStart;
  // The sign of the glide's way: null until a step shows it, 0 once the
  // glide has been past an end, where a spring turns it back.
  double? _glideWay;
  // The phase the notifications say; [phase] holds a glide or an app's
  // scroll that ended before a frame heard it.
  MotionScrollPhase _said = MotionScrollPhase.idle;
  bool _unheard = false;
  int _entries = 0;

  /// The scroll view's metrics from its latest notification, or null before
  /// its first.
  ScrollMetrics? get metrics => _metrics.value;

  /// What the content is doing.
  MotionScrollPhase get phase => _phase.value;

  /// The position of the scroll view the latest notification came from: to
  /// scroll it to its start when the status bar is tapped, say.
  ScrollPosition? get position => _position;

  /// Where the content comes to rest while it glides on after a finger let
  /// go of it, or null in any other phase.
  ///
  /// UIKit: a decelerating `UIScrollView`'s target offset. Flutter keeps a
  /// glide's simulation to its scroll position, so this one is the
  /// position's physics run on from the glide's second frame at the speed of
  /// its first, timed by the frames: known a frame into the glide, and off
  /// by the friction of one frame.
  double? get glideTarget => _glideTarget;

  /// Follows [notification] if it is a scroll or scroll metrics
  /// notification [predicate] accepts; lets every notification bubble on.
  bool handle(Notification notification) {
    final scroll = switch (notification) {
      ScrollNotification() => notification,
      ScrollMetricsNotification() => notification.asScrollUpdate(),
      _ => null,
    };
    if (scroll == null || !predicate(scroll)) return false;
    final metrics = scroll.metrics.copyWith();
    final context = scroll.context;
    if (context != null && context.mounted) {
      _position = Scrollable.maybeOf(context)?.position ?? _position;
    }
    final t = clock.now;
    final frame = clock.stamp(
      SchedulerBinding.instance.currentSystemFrameTimeStamp,
    );
    if (notification is! ScrollMetricsNotification) {
      _follow(scroll, metrics, t, frame);
    }
    if (!_same(metrics, this.metrics)) _metrics.write(t, metrics);
    return false;
  }

  void _follow(
    ScrollNotification notification,
    ScrollMetrics metrics,
    double t,
    double frame,
  ) {
    var next = _next(notification, _said);
    if (next == MotionScrollPhase.decelerating &&
        _said != MotionScrollPhase.decelerating) {
      _glideStart = null;
      _glideWay = null;
    }
    if (next == MotionScrollPhase.decelerating &&
        notification is ScrollUpdateNotification &&
        _turnsBack(notification.scrollDelta ?? 0, metrics)) {
      next = MotionScrollPhase.programmatic;
    }
    if (notification is ScrollEndNotification &&
        _flungIntoEnd(notification, metrics)) {
      _go(t, MotionScrollPhase.decelerating);
      _glideTarget = metrics.pixels;
    } else if (next == MotionScrollPhase.decelerating) {
      if (_glideStart == null) {
        _glideStart = (pixels: metrics.pixels, t: frame);
      } else {
        _glideTarget ??= _glideFrom(metrics, frame);
      }
    }
    _go(t, next);
  }

  void _go(double t, MotionScrollPhase next) {
    _said = next;
    final holds =
        phase == MotionScrollPhase.decelerating ||
        phase == MotionScrollPhase.programmatic;
    if (next == MotionScrollPhase.idle && _unheard && holds) {
      SchedulerBinding.instance.ensureVisualUpdate();
      return;
    }
    _write(t, next);
  }

  void _write(double t, MotionScrollPhase next) {
    if (next != MotionScrollPhase.decelerating) {
      _glideTarget = null;
      _glideStart = null;
      _glideWay = null;
    }
    if (next == phase) return;
    _phase.write(t, next);
    if (next == MotionScrollPhase.idle) return;
    _unheard = true;
    final entry = ++_entries;
    // After the frame: a phase is heard once a frame has published it, and
    // the idle it held is for the frame after.
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _heard(entry),
      debugLabel: 'MotionScroll.heard',
    );
  }

  void _heard(int entry) {
    if (entry != _entries) return;
    _unheard = false;
    if (_said == MotionScrollPhase.idle) _write(clock.now, _said);
  }

  // A glide's own turn heads for where it comes to rest, as a snap's spring
  // that set off the other way does. A step shorter than a device pixel, as
  // a glide's first can be, shows no way.
  bool _turnsBack(double step, ScrollMetrics metrics) {
    final before = metrics.pixels - step;
    bool inside(double pixels) =>
        pixels >= metrics.minScrollExtent && pixels <= metrics.maxScrollExtent;
    if (!inside(before) || !inside(metrics.pixels)) {
      _glideWay = 0;
      return false;
    }
    if (step.abs() < 1 / metrics.devicePixelRatio) return false;
    final way = _glideWay ??= step.sign;
    final target = _glideTarget;
    return way != 0 &&
        step.sign != way &&
        target != null &&
        (target - before) * step < 0;
  }

  static bool _flungIntoEnd(ScrollEndNotification end, ScrollMetrics metrics) {
    final velocity = end.dragDetails?.primaryVelocity;
    if (velocity == null || velocity == 0 || !metrics.hasContentDimensions) {
      return false;
    }
    final toEnd = axisDirectionIsReversed(metrics.axisDirection)
        ? velocity
        : -velocity;
    return toEnd < 0
        ? metrics.pixels <= metrics.minScrollExtent
        : metrics.pixels >= metrics.maxScrollExtent;
  }

  // A glide's simulation runs out well within this many seconds.
  static const double _glideHorizon = 10;

  double? _glideFrom(ScrollMetrics metrics, double t) {
    final start = _glideStart!;
    final position = _position;
    if (position == null || t <= start.t) return null;
    final velocity = (metrics.pixels - start.pixels) / (t - start.t);
    final glide = position.physics.createBallisticSimulation(metrics, velocity);
    return glide?.x(_glideHorizon) ?? metrics.pixels;
  }

  static MotionScrollPhase _next(
    ScrollNotification notification,
    MotionScrollPhase phase,
  ) {
    final user = phase.byUser;
    return switch (notification) {
      ScrollStartNotification(dragDetails: _?) => MotionScrollPhase.dragging,
      ScrollStartNotification() =>
        user ? MotionScrollPhase.decelerating : MotionScrollPhase.programmatic,
      ScrollUpdateNotification(dragDetails: _?) ||
      OverscrollNotification(dragDetails: _?) => MotionScrollPhase.dragging,
      ScrollUpdateNotification() || OverscrollNotification() =>
        user
            ? MotionScrollPhase.decelerating
            : phase == MotionScrollPhase.idle
            ? MotionScrollPhase.programmatic
            : phase,
      ScrollEndNotification() => MotionScrollPhase.idle,
      _ => phase,
    };
  }

  static bool _same(ScrollMetrics a, ScrollMetrics? b) =>
      b != null &&
      a.pixels == b.pixels &&
      a.axisDirection == b.axisDirection &&
      a.hasContentDimensions == b.hasContentDimensions &&
      (!a.hasContentDimensions ||
          (a.minScrollExtent == b.minScrollExtent &&
              a.maxScrollExtent == b.maxScrollExtent)) &&
      (!a.hasViewportDimension ||
          !b.hasViewportDimension ||
          a.viewportDimension == b.viewportDimension);
}

/// How far the scroll views [node] is in have scrolled their content from
/// its start, [node] itself included where it is one, up to [ancestor]
/// (left out) or the view when null.
///
/// Added to a point under [node] in global coordinates, or in [ancestor]'s,
/// it gives the point in the content of those scroll views, which a scroll
/// does not move: a motion that keeps its place there moves with the content
/// in the frame it scrolls, as a `Matched` flight does.
///
/// Counts the scroll views built on [RenderViewportBase], such as
/// [ListView], [GridView], [PageView] and [CustomScrollView], and takes no
/// rotation or scale between them into account.
Offset scrollOffsetOf(RenderObject node, {RenderObject? ancestor}) {
  var scrolled = Offset.zero;
  for (
    RenderObject? above = node;
    above != null && !identical(above, ancestor);
    above = above.parent
  ) {
    if (above is! RenderViewportBase) continue;
    final offset = above.offset;
    final pixels = offset.hasPixels ? offset.pixels : 0.0;
    scrolled += switch (above.axisDirection) {
      AxisDirection.down => Offset(0, pixels),
      AxisDirection.up => Offset(0, -pixels),
      AxisDirection.right => Offset(pixels, 0),
      AxisDirection.left => Offset(-pixels, 0),
    };
  }
  return scrolled;
}
