part of 'tab_bar.dart';

/// What a minimizing bar reads of its motion: the hint scale, the morph to
/// the circle, the accessory's two axes and whether the bar is minimized;
/// and the collapse it gives the bar below it.
final class _MinimizeFrames(final TabBarMinimizeMotion motion)
    implements GlassSelectorCollapse {
  late final hint = motion.select((m) => m.hint);
  @override
  late final morph = motion.select((m) => m.morph);
  late final searchCircleMorph = motion.select((m) => m.searchCircleMorph);
  @override
  late final press = motion.select((m) => m.press);
  late final accessoryX = motion.select((m) => m.accessoryX);
  late final accessoryY = motion.select((m) => m.accessoryY);
  late final accessoryShown = motion.select((m) => m.accessoryShown);
  late final accessoryGone = motion.select((m) => m.accessoryGone);
  late final minimized = motion.select((m) => m.minimized);

  /// Whether the group runs right to left, which puts the circle at its
  /// right.
  bool rtl = false;

  /// The record the bar lays out by.
  GlassTabBarMetrics metrics = GlassTabBarMetrics.compact;

  /// Whether the bar hosts an accessory, which bounds a wide group.
  bool hosted = false;

  @override
  Rect circleIn(Size size) =>
      _circleIn(_groupIn(size, metrics, hosted: hosted), metrics, rtl: rtl);

  @override
  bool get takesFinger => motion.minimized;

  @override
  Listenable get takesFingerChanges => minimized;

  @override
  void pressDown(double t, double x) => motion.pressDown(t, x);

  @override
  bool pressMove(double t, double x) => motion.pressMove(t, x);

  @override
  void pressUp(double t) => motion.pressUp(t);

  @override
  void pressCancel(double t) => motion.pressCancel(t);

  @override
  void activate() => motion.setMinimized(motion.clock.now, minimized: false);
}

/// The bar group in a box of [size]: the box, or for a [hosted] bar whose
/// [metrics] bound its group, that bound at the middle. A wide bar that hosts
/// nothing minimizes to the box's leading end however wide its tabs, as iOS's
/// collapsed item follows the bar's widest layout; only the hosted group is
/// measured.
Rect _groupIn(Size size, GlassTabBarMetrics metrics, {required bool hosted}) {
  final limit = hosted ? metrics.hostedMaximum : null;
  final width = limit == null ? size.width : math.min(size.width, limit);
  return Rect.fromLTWH((size.width - width) / 2, 0, width, size.height);
}

/// The minimized bar's circle in [group]: 48 points, 7 inside its leading
/// and bottom edges, so 28 from a phone's side and bottom as the measured
/// search tab circle; a wide bar's 44, flush (tab bar minimize passport).
Rect _circleIn(Rect group, GlassTabBarMetrics metrics, {required bool rtl}) {
  final inset = metrics.minimizedInset;
  final diameter = metrics.minimizedSize;
  return Rect.fromLTWH(
    rtl ? group.right - inset - diameter : group.left + inset,
    group.bottom - inset - diameter,
    diameter,
    diameter,
  );
}

/// A tab bar that minimizes into a circle as the followed content scrolls,
/// with its bottom accessory and search tab under the same motion.
class const _MinimizingBar({
  required final GlassTabBarMinimizeBehavior behavior,
  required final Widget? accessory,
  required final GlassTabBarSearch? search,
  required final GlassTabBarMetrics metrics,
  required final GlassTabBarStyle look,
  required final _BarBuilder bar,
  final GlassTabBarAccessoryBuilder? accessoryBuilder,
  final Widget? Function(ValueListenable<double> minimized)? circleBuilder,
}) extends StatefulWidget {
  @override
  State<_MinimizingBar> createState() => _MinimizingBarState();
}

class _MinimizingBarState() extends State<_MinimizingBar> {
  late final _MinimizeFrames _body = _MinimizeFrames(
    TabBarMinimizeMotion(
      behavior: widget.behavior,
      clock: MotionClockScope.of(context),
    ),
  );

  double get _now => _body.motion.clock.now;
  ValueListenable<MotionScroll?>? _active;
  Listenable? _taps;
  MotionScroll? _scroll;
  MotionSelection<Object?>? _scrolling;
  MotionScrollPhase _phase = MotionScrollPhase.idle;

  // The accessory the app took away, kept while it dematerializes.
  Widget? _leaving;

  @override
  void initState() {
    super.initState();
    widget.search?.controller.addListener(_searched);
  }

  bool _hearsAccessory = false;

  void _accessoryGone() {
    if (!_body.accessoryGone.value || _leaving == null || !mounted) return;
    setState(() => _leaving = null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hearsAccessory) {
      _hearsAccessory = true;
      _body.accessoryGone.addListener(_accessoryGone);
      if (widget.accessory == null) {
        _body.motion.showAccessory(_now, shown: false, animated: false);
      }
      if (_searching) {
        _body.motion.setSearching(_now, searching: true, animated: false);
      }
    }
    final taps = GlassContentScroll.maybeStatusBarTapsOf(context);
    if (!identical(taps, _taps)) {
      _taps?.removeListener(_scrolledToTop);
      _taps = taps?..addListener(_scrolledToTop);
    }
    final active = GlassContentScroll.maybeFollowedOf(context);
    if (identical(active, _active)) return;
    _active?.removeListener(_follow);
    _active = active;
    active?.addListener(_follow);
    _follow();
  }

  @override
  void didUpdateWidget(_MinimizingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final had = oldWidget.accessory;
    final has = widget.accessory;
    if ((had == null) != (has == null)) {
      _leaving = has == null ? had : null;
      _body.motion.showAccessory(_now, shown: has != null, animated: true);
    }
    if (oldWidget.behavior != widget.behavior) {
      _body.motion.setBehavior(_now, widget.behavior);
    }
    if (!identical(oldWidget.search?.controller, widget.search?.controller)) {
      oldWidget.search?.controller.removeListener(_searched);
      widget.search?.controller.addListener(_searched);
      _searched();
    }
  }

  @override
  void dispose() {
    _taps?.removeListener(_scrolledToTop);
    _body.accessoryGone.removeListener(_accessoryGone);
    widget.search?.controller.removeListener(_searched);
    _active?.removeListener(_follow);
    _scrolling?.removeRenderListener(_scrolled);
    super.dispose();
  }

  bool get _searching => widget.search?.controller.isOpen ?? false;

  // An open search takes the bar from the scroll through the same collapsed
  // morph: the scroll-away starts over from where the bar stands.
  void _searched() {
    _body.motion.setSearching(_now, searching: _searching);
  }

  void _follow() {
    final next = _active?.value;
    if (identical(next, _scroll)) return;
    _scrolling?.removeRenderListener(_scrolled);
    final away = _body.motion.scrollAway;
    if (_phase != MotionScrollPhase.idle) {
      _body.motion.advance(_now);
      away.endDrag(decelerates: false);
    }
    final metrics = next?.metrics;
    away.last = metrics != null && metrics.hasContentDimensions
        ? metrics.pixels
        : null;
    _scroll = next;
    _phase = MotionScrollPhase.idle;
    final scrolling = _scrolling = next?.select((s) => (s.phase, s.metrics));
    scrolling?.addRenderListener(_scrolled);
  }

  void _scrolled() {
    final scroll = _scroll;
    final metrics = scroll?.metrics;
    if (scroll == null || metrics == null || !metrics.hasContentDimensions) {
      return;
    }
    final away = _body.motion.scrollAway;
    final phase = scroll.phase;
    final previous = _phase;
    _phase = phase;
    final offset = metrics.pixels;
    final min = metrics.minScrollExtent;
    final max = metrics.maxScrollExtent;
    if (!_body.motion.behavior.minimizes || _searching) {
      away.last = offset;
      return;
    }
    _body.motion.advance(_now);
    if (phase == MotionScrollPhase.dragging &&
        previous != MotionScrollPhase.dragging) {
      away.beginDrag();
    }
    // A drag that began and went into its glide within one frame is heard
    // only as its glide.
    if (phase == MotionScrollPhase.decelerating && !previous.byUser) {
      away.beginDrag();
      away.endDrag(decelerates: true);
    }
    if (previous == MotionScrollPhase.dragging &&
        phase != MotionScrollPhase.dragging) {
      away.endDrag(decelerates: phase == MotionScrollPhase.decelerating);
    }
    switch (phase) {
      case MotionScrollPhase.dragging:
        away.scroll(offset, min: min, max: max, tracking: true);
      case MotionScrollPhase.decelerating:
        away.scroll(
          scroll.glideTarget ?? offset,
          min: min,
          max: max,
          tracking: false,
          position: offset,
        );
      case MotionScrollPhase.programmatic || MotionScrollPhase.idle:
        if (previous == MotionScrollPhase.decelerating) {
          // A glide that stops at an end, as a clamped fling does, reaches
          // it in the frame it stops in, bound for where it was going; one
          // the app takes over arrives nowhere.
          if (phase == MotionScrollPhase.idle) {
            away.scroll(
              away.last ?? offset,
              min: min,
              max: max,
              tracking: false,
              position: offset,
            );
          }
          away.endDeceleration();
        }
        away.last = offset;
    }
  }

  // The status bar's tap expands a minimized bar at once, wherever the
  // content still is; a scroll the app drives only records its offset.
  void _scrolledToTop() {
    if (!_body.motion.behavior.minimizes || _searching) return;
    _body.motion.advance(_now);
    _body.motion.scrollAway.scrollToTop();
  }

  @override
  Widget build(BuildContext context) {
    final accessory = widget.accessory ?? _leaving;
    final metrics = widget.metrics;
    final rtl = context.isRightToLeft;
    final circle = widget.circleBuilder?.call(_body.searchCircleMorph);
    final hasCircle = circle != null;
    _body
      ..rtl = rtl
      ..metrics = metrics
      ..hosted = accessory != null || hasCircle;
    if (widget.search case final search?) {
      return MotionScope(
        motion: _body.motion,
        child: _SearchTabBar(
          search: search,
          metrics: metrics,
          minimize: _body,
          accessory: accessory,
          accessoryBuilder: widget.accessoryBuilder,
          look: widget.look,
          bar: widget.bar,
        ),
      );
    }
    final host = switch ((hasCircle, accessory != null)) {
      (true, true) => TabBarHost.circleWithAccessory,
      (true, false) => TabBarHost.circle,
      (false, true) => TabBarHost.accessory,
      (false, false) => TabBarHost.none,
    };
    return MotionScope(
      motion: _body.motion,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          _body.motion.extent = width;
          final bar = SizedBox(
            width: width,
            height: metrics.height,
            child: _CircleTabBar(
              circle: circle,
              metrics: metrics,
              minimized: _body.searchCircleMorph,
              bar: widget.bar(_body, host: host),
            ),
          );
          if (accessory == null) {
            return MotionTransition(scale: _body.hint, child: bar);
          }
          final size = Size(
            width,
            GlassTabBar.groupHeight(metrics, accessory: true),
          );
          return SizedBox.fromSize(
            size: size,
            child: MotionTransition(
              scale: _body.hint,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _BesideIslands(
                      child: _Accessory(
                        body: _body,
                        places: _accessoryPlaces(
                          size,
                          metrics,
                          rtl: rtl,
                          hasCircle: hasCircle,
                        ),
                        look: widget.look,
                        builder: widget.accessoryBuilder,
                        child: accessory,
                      ),
                    ),
                  ),
                  Positioned(left: 0, right: 0, bottom: 0, child: bar),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The accessory's places in a bar group of [size]: across the group above
/// the bar, and level with the minimized circle, 14 after it, to the
/// group's trailing end less the circle's inset.
_AccessoryPlaces _accessoryPlaces(
  Size size,
  GlassTabBarMetrics metrics, {
  required bool rtl,
  required bool hasCircle,
}) {
  final g = tabBarGroupGeometry(
    size: size,
    metrics: metrics,
    hasTrailing: hasCircle,
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  );
  return (
    expanded: g.expandedAccessory,
    inline: g.inlineAccessory,
    searching: null,
  );
}
