import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/keyboard.dart'
    show GlassKeyboardScope;
import 'package:apple_liquid_glass/src/widgets/controls/scroll_indicator.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/pinned_headers.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassKeyboardDismissBehavior;
export 'package:apple_liquid_glass/motion/widgets.dart' show MotionScroll;

/// What stands at a bar's edge for the content scrolled under it.
@internal
extension BarEdgeScroll on MotionScroll {
  /// Shows or hides [part] at [t] for where the content is: on its animation
  /// while the content moves, and at once where it [appears] with the content
  /// already there or the content jumps. A scroll that comes to rest leaves a
  /// fade on its way alone.
  void turn(
    Presence part,
    double t, {
    required bool shown,
    required bool appears,
  }) {
    final heads = switch (part.status) {
      PresenceStatus.shown || PresenceStatus.opening => true,
      PresenceStatus.hidden || PresenceStatus.leaving => false,
    };
    if (heads == shown && !appears) return;
    final moving = position?.isScrollingNotifier.value ?? false;
    part.turn(t, shown: shown, animated: !appears && moving);
  }
}

/// Marks the scroll view the bars of its page follow, and draws its edge
/// effects where its content passes under them.
///
/// UIKit: a `UIScrollView` whose edge a bar observes
/// (`contentScrollView(for:)`). SwiftUI: the scroll view a `NavigationStack`
/// or `TabView` finds. Flutter: `PrimaryScrollController`, without the
/// controller.
///
/// Wrap the page's main scroll view in it: the navigation bar fades its title
/// and the tab bar minimizes from it, through its notifications, so any
/// scrollable works without a controller. [notificationPredicate] selects the
/// scroll view among nested ones (depth 0 by default). Each page of a
/// `PageView` has its own; the bars follow the latest one shown. Inside a
/// `GlassPageScaffold` the content scrolls under the bars, and each edge effect
/// fades in, on a 0.35 s spring, once content lies under its bar; it fades only
/// while the content moves on its own or under a finger, and a jump of the
/// content shows or hides it at once, as UIKit does.
///
/// A tap on the status bar sends it to its top ([onScrollToTop]) while its
/// page is in front, or, outside a page, while its own top is what a touch
/// at the top of the screen hits: under a `GlassFloatingTabBar` or a
/// `GlassTabScaffold`, a page in front without a scroll view of its own
/// leaves the pages under it in place. An app's own bars read the scroll view
/// they follow and the taps through [maybeFollowedOf] and
/// [maybeStatusBarTapsOf].
///
/// Over each vertical scroll view inside it, it shows iOS 27's scroll
/// indicator ([GlassScrollIndicator]) through the scroll views' own
/// `ScrollBehavior.buildScrollbar`, in place of the platform's scrollbar:
/// it shows while the content scrolls and hides after it, and a finger held
/// on it scrubs the content. The first scroll view keeps its track clear of
/// the bars, the home indicator and the display's corners; a scroll view
/// inside another keeps it within its own box, since the insets it reads
/// are its page's, or none where a list around it took them.
///
/// The scroll views inside it move by whole device pixels
/// ([WholePixelScrollPhysics]), so the glass on their content moves along as it
/// was drawn. One given physics of its own that answer a drag, such as
/// [BouncingScrollPhysics], scrolls on those alone.
///
/// Fitted to iPhone 16 Pro frames: the edge effect's spring (bars passport,
/// "Inline title, large title, edge effect").
///
/// See also:
///
///  * `GlassPageScaffold`, the page whose bars follow it.
///  * [GlassScrollEdgeEffects], the effects it draws.
///  * `GlassSafeAreaBar`, a bar of an app that it draws an edge effect under.
///  * [GlassScrollIndicator], the indicator it shows.
class const GlassContentScroll({
  /// The scroll view.
  required final Widget child,

  /// The effects at its top and bottom edges.
  final GlassScrollEdgeEffects edgeEffects = const GlassScrollEdgeEffects(),

  /// Which scroll notifications come from the page's scroll view.
  final ScrollNotificationPredicate notificationPredicate =
      defaultScrollNotificationPredicate,

  /// Called in place of scrolling the content to its top when the status bar
  /// is tapped, for content whose top is not a scroll offset, such as a feed
  /// laid out from estimated heights; null scrolls to the top end, the start
  /// of a list or the far end of a list that grows from the bottom, as
  /// UIKit's `scrollsToTop` does.
  final VoidCallback? onScrollToTop,

  /// How a drag on the scroll view lets the software keyboard go, as
  /// `UIScrollView.keyboardDismissMode` does; manual by default.
  ///
  /// [GlassKeyboardDismissBehavior.onDrag] puts Flutter's
  /// [ScrollViewKeyboardDismissBehavior.onDrag] into the scroll behavior of
  /// the scroll views inside, each of which lets the keyboard go as a drag
  /// first scrolls it; a scroll from code leaves it.
  /// [GlassKeyboardDismissBehavior.manual] leaves the scroll behavior's own.
  ///
  /// [GlassKeyboardDismissBehavior.interactive] wraps the scroll view in a
  /// [GlassKeyboardDismissRegion]: the keyboard follows a finger that drags
  /// down into it, and [GlassKeyboard.heightOf] with it. Where the platform
  /// does not track the keyboard, anywhere but on iOS under a
  /// `GlassPlatformScope`, the region does nothing, and a drag lets the
  /// keyboard go as [GlassKeyboardDismissBehavior.onDrag] does.
  final GlassKeyboardDismissBehavior keyboardDismissBehavior =
      GlassKeyboardDismissBehavior.manual,

  /// Whether the vertical scroll views inside show their scroll indicator, as
  /// UIKit's `showsVerticalScrollIndicator` and SwiftUI's
  /// `scrollIndicators(_:)` say; true by default.
  final bool showsIndicators = true,

  /// A value that flashes the scroll indicators each time it changes, as
  /// SwiftUI's `scrollIndicatorsFlash(trigger:)` does: each indicator whose
  /// content does not fit fades in, shows for a moment and fades out, as
  /// UIKit's `flashScrollIndicators()` does.
  final Object? indicatorsFlashTrigger,
  super.key,
}) extends StatefulWidget {
  /// Marks [child] as the page's scroll view.
  this;

  /// The scroll view the bars around [context] follow, the latest onstage
  /// [GlassContentScroll] to claim the page, the floating tab bar or the tab
  /// scaffold [context] is in, or null outside them.
  ///
  /// An app's own bar minimizes or fades a title from it, as UIKit's bars
  /// observe `contentScrollView(for:)`. It changes without a rebuild:
  /// listen to it.
  static ValueListenable<MotionScroll?>? maybeFollowedOf(
    BuildContext context,
  ) => GlassChrome.maybeOf(context)?.active;

  /// Notifies in the frame of each tap on the status bar that sends a
  /// scroll view around [context] to its top, before the scroll view moves,
  /// or null outside a page, a floating tab bar or a tab scaffold.
  ///
  /// A minimized tab bar expands on it at once, as iOS 27's does while the
  /// content is still far from its top.
  static Listenable? maybeStatusBarTapsOf(BuildContext context) =>
      GlassChrome.maybeOf(context)?.taps;

  @override
  State<GlassContentScroll> createState() => _GlassContentScrollState();
}

class _GlassContentScrollState() extends State<GlassContentScroll> {
  late final MotionClock _clock;
  // One scroll for the state's life: an inline predicate rebuilt in a glide
  // keeps the glide.
  late final MotionScroll _scroll = MotionScroll(
    predicate: (notification) => widget.notificationPredicate(notification),
    clock: _clock,
  );
  late final MotionSelection<ScrollMetrics?> _metrics;
  late final _top = PartPresence.scrollEdge(clock: _clock);
  late final _bottom = PartPresence.scrollEdge(clock: _clock);
  GlassChrome? _chrome;
  final _tapBand = GlobalKey(debugLabel: 'GlassContentScroll');
  final _bare = FollowedScroll();
  ChromeTaps? _bandTaps;
  bool _laidOut = false;
  final _pinned = PinnedHeaders();
  late final _flashes = MotionSignal<Object?>(
    widget.indicatorsFlashTrigger,
    clock: _clock,
  );

  @override
  void initState() {
    super.initState();
    _clock = MotionClockScope.of(context);
    _metrics = _scroll.select((s) => s.metrics)..addRenderListener(_scrolled);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chrome = GlassChrome.maybeOf(context);
    if (!_followedBySameBars(chrome, _chrome)) _release();
    _chrome = chrome;
    _scrolled();
    if (TickerMode.valuesOf(context).enabled) _claim();
  }

  @override
  void didUpdateWidget(GlassContentScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.indicatorsFlashTrigger != widget.indicatorsFlashTrigger) {
      _flashes.write(_clock.now, widget.indicatorsFlashTrigger);
    }
  }

  // The content's mask while it lies on glass, which its bands fade toward.
  GlassScrollEdgeMask? _mask;

  @override
  void dispose() {
    _release();
    _mask?.dispose();
    _bare.dispose();
    _metrics.removeRenderListener(_scrolled);
    _pinned.dispose();
    super.dispose();
  }

  // A scaffold around this one rebuilds with a new chrome for the same bars:
  // only other bars take the claim away, or the bars would drop the scroll
  // view for a frame and a large title scrolled away would come back.
  static bool _followedBySameBars(GlassChrome? a, GlassChrome? b) {
    if (a == null || b == null) return identical(a, b);
    return identical(a.active, b.active) &&
        _followedBySameBars(a.outer, b.outer);
  }

  // The bars follow the claimed scroll view by swapping their render
  // listeners, without building, so the claim takes effect at once.
  void _claim() {
    for (var scope = _chrome; scope != null; scope = scope.outer) {
      scope.active.follow(_scroll, _scrollToTop);
    }
    _placeBand();
  }

  void _release() {
    for (var scope = _chrome; scope != null; scope = scope.outer) {
      scope.active.release(_scroll);
    }
    _bare.release(_scroll);
    _dropBand();
  }

  // Outside any page the status bar's tap reaches the scroll view through
  // its own box, under the root around it; in a page, through the page's
  // band.
  void _placeBand() {
    var scope = _chrome;
    while (scope != null && scope.band == null) {
      scope = scope.outer;
    }
    final taps = scope == null ? _chrome?.taps : null;
    if (taps != null) _bare.follow(_scroll, _scrollToTop);
    if (identical(taps, _bandTaps)) return;
    _dropBand();
    _bandTaps = taps?..addBand(_tapBand, _bare);
  }

  void _dropBand() {
    _bandTaps?.removeBand(_tapBand, _bare);
    _bandTaps = null;
  }

  // What a tap on the status bar does: the widget's own start, or the
  // scroll to the top end, as UIKit's `scrollsToTop` does.
  void _scrollToTop() {
    if (widget.onScrollToTop case final custom?) return custom();
    final position = _scroll.position;
    if (position == null || !position.hasPixels) return;
    position
        .animateTo(
          position.axisDirection == AxisDirection.up
              ? position.maxScrollExtent
              : position.minScrollExtent,
          duration: ScrollToTopCurve.duration,
          curve: const ScrollToTopCurve(),
        )
        .ignore();
  }

  // A glide that starts while the scroll still reads as a drag starts at
  // the finger's release; one that does not know where it rests yet is
  // still that release's, as the scroll works out its target.
  bool _released() => switch (_scroll.phase) {
    MotionScrollPhase.dragging => true,
    MotionScrollPhase.decelerating => _scroll.glideTarget == null,
    MotionScrollPhase.idle || MotionScrollPhase.programmatic => false,
  };

  void _scrolled() {
    final after = _chrome?.edges.scrolledUnderAfter ?? 0;
    final metrics = _scroll.metrics;
    final laidOut = metrics != null && metrics.hasContentDimensions;
    // Content under a bar when the page appears shows its effect at once.
    final appears = laidOut && !_laidOut;
    _laidOut = laidOut;
    final (above, below) = laidOut
        ? switch (metrics.axisDirection) {
            AxisDirection.down => (metrics.extentBefore, metrics.extentAfter),
            AxisDirection.up => (metrics.extentAfter, metrics.extentBefore),
            AxisDirection.left || AxisDirection.right => (0.0, 0.0),
          }
        : (0.0, 0.0);
    _show(_top, above > after + 0.5, appears);
    _show(_bottom, below > 0.5, appears);
  }

  void _show(Presence edge, bool shown, bool appears) =>
      _scroll.turn(edge, _clock.now, shown: shown, appears: appears);

  /// How far a band reaches past a floating bar at the bottom, soft or
  /// hard alike: the bar's length in UIKit's layout, 86 points over a 76
  /// point toolbar and 93 over an 83 point tab bar, where a custom bar's
  /// band is as tall as the bar (bars passport, "Hard band (thin film):
  /// fully explained", iOS 27.2 simulator).
  static const double _floatingReach = 10;

  /// The band [style] draws over [bar]: none, or whether it is hard and
  /// how far it reaches past the bar's extent.
  static ({bool hard, double past})? _band(
    GlassScrollEdgeEffect style,
    GlassBarEdge? bar,
  ) => switch ((style, bar)) {
    (GlassScrollEdgeEffect.hidden, _) => null,
    (GlassScrollEdgeEffect.soft, GlassBarEdge.floating) => (
      hard: false,
      past: _floatingReach,
    ),
    (GlassScrollEdgeEffect.soft, _) => (hard: false, past: 0),
    (GlassScrollEdgeEffect.hard, GlassBarEdge.floating) => (
      hard: true,
      past: _floatingReach,
    ),
    (GlassScrollEdgeEffect.hard, _) => (hard: true, past: 0),
    (_, GlassBarEdge.navigation) => (hard: true, past: 0),
    (_, GlassBarEdge.floating) => null,
    _ => (hard: false, past: 0),
  };

  @override
  Widget build(BuildContext context) {
    final renderer = GlassRendererScope.of(context);
    final edges = _chrome?.edges;
    final top = _band(
      widget.edgeEffects.top,
      edges?.top,
    );
    final bottom = _band(
      widget.edgeEffects.bottom,
      edges?.bottom,
    );
    final page =
        edges?.background ??
        GlassDynamicColor.resolve(GlassColors.systemBackground, context);
    // On glass the band fades the content toward the glass, by masking it,
    // on an opaque fill toward the page (iOS 27.2: in a floating sheet the
    // pocket replays the blurred glass behind the content, docked the page's
    // colour).
    final onGlass = GlassMaterialContext.of(context).isGlass;
    final mask = onGlass ? _mask ??= GlassScrollEdgeMask() : null;
    final background = onGlass ? page.withValues(alpha: 0) : page;
    final padding = MediaQuery.paddingOf(context);
    final topExtent = edges?.topExtent ?? padding.top;
    final bottomExtent = edges?.bottomExtent ?? padding.bottom;
    final after = edges?.scrolledUnderAfter ?? 0;
    final configuration = ScrollConfiguration.of(context);
    final scrollView = ScrollConfiguration(
      behavior: _IndicatorBehavior(
        after <= 0
            ? configuration
            : configuration.copyWith(
                physics: LargeTitleScrollPhysics(
                  collapseExtent: after,
                  released: _released,
                  parent: configuration.getScrollPhysics(context),
                ),
              ),
        shows: widget.showsIndicators,
        collapse: after,
        flashTrigger: _flashes,
        keyboardDismissBehavior: switch (widget.keyboardDismissBehavior) {
          GlassKeyboardDismissBehavior.manual => null,
          GlassKeyboardDismissBehavior.onDrag =>
            ScrollViewKeyboardDismissBehavior.onDrag,
          GlassKeyboardDismissBehavior.interactive =>
            GlassKeyboardScope.dismissesOf(context)
                ? null
                : ScrollViewKeyboardDismissBehavior.onDrag,
        },
      ),
      child: widget.child,
    );
    final content =
        widget.keyboardDismissBehavior ==
            GlassKeyboardDismissBehavior.interactive
        ? GlassKeyboardDismissRegion(child: scrollView)
        : scrollView;
    return MotionScope(
      motion: _top,
      child: MotionScope(
        motion: _bottom,
        child: NotificationListener<Notification>(
          onNotification: _scroll.handle,
          child: Stack(
            key: _tapBand,
            fit: StackFit.passthrough,
            children: [
              ScrollEdgeMasked(
                mask: mask,
                child: PinnedHeaderScope(
                  top: topExtent,
                  collapse: after,
                  headers: _pinned,
                  child: content,
                ),
              ),
              if (top != null && topExtent > 0)
                Positioned.fill(
                  child: renderer.buildScrollEdge(
                    context,
                    GlassScrollEdgeDetails(
                      edge: AxisDirection.up,
                      hard: top.hard,
                      extent: topExtent - after,
                      systemExtent: math.min(
                        edges?.topSystemExtent ?? topExtent,
                        topExtent - after,
                      ),
                      presence: _top.progressListenable,
                      background: background,
                      reach: _pinned,
                      mask: mask,
                    ),
                  ),
                ),
              if (bottom != null && bottomExtent > 0)
                Positioned.fill(
                  child: renderer.buildScrollEdge(
                    context,
                    GlassScrollEdgeDetails(
                      edge: AxisDirection.down,
                      hard: bottom.hard,
                      extent: bottomExtent + bottom.past,
                      presence: _bottom.progressListenable,
                      background: background,
                      mask: mask,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The scroll behavior of the scroll views a [GlassContentScroll] holds: its
/// [parent]'s, with iOS 27's indicator over each vertical one in place of the
/// platform's scrollbar, unless it [shows] none, and its
/// [keyboardDismissBehavior] where it has one.
///
/// The first vertical scroll view takes the page's insets at its place, less
/// the large title's [collapse], since UIKit lays the track out under the
/// collapsed bar, and the display's corners; one inside it takes neither
/// (`GlassContentScroll`).
final class const _IndicatorBehavior(
  final ScrollBehavior parent, {
  required final bool shows,
  required final double collapse,
  required final ValueListenable<Object?> flashTrigger,
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior,
}) extends ScrollBehavior {
  this;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final controller = details.controller;
    if (!shows ||
        controller == null ||
        axisDirectionToAxis(details.direction) != Axis.vertical) {
      return child;
    }
    if (context.getInheritedWidgetOfExactType<_IndicatorShown>() != null) {
      return GlassScrollIndicator(
        controller: controller,
        flashTrigger: flashTrigger,
        child: child,
      );
    }
    final padding = MediaQuery.paddingOf(context);
    return GlassScrollIndicator(
      controller: controller,
      insets: EdgeInsets.only(
        top: math.max(0, padding.top - collapse),
        bottom: padding.bottom,
      ),
      displayCorners:
          MediaQuery.maybeDisplayCornerRadiiOf(context) ??
          const BorderRadius.all(
            Radius.circular(SheetMotion.fallbackDisplayRadius),
          ),
      flashTrigger: flashTrigger,
      child: _IndicatorShown(child: child),
    );
  }

  @override
  bool shouldNotify(_IndicatorBehavior oldDelegate) =>
      shows != oldDelegate.shows ||
      collapse != oldDelegate.collapse ||
      !identical(flashTrigger, oldDelegate.flashTrigger) ||
      keyboardDismissBehavior != oldDelegate.keyboardDismissBehavior ||
      parent.runtimeType != oldDelegate.parent.runtimeType ||
      parent.shouldNotify(oldDelegate.parent);

  @override
  TargetPlatform getPlatform(BuildContext context) =>
      parent.getPlatform(context);

  @override
  Set<PointerDeviceKind> get dragDevices => parent.dragDevices;

  @override
  MultitouchDragStrategy getMultitouchDragStrategy(BuildContext context) =>
      parent.getMultitouchDragStrategy(context);

  @override
  Set<LogicalKeyboardKey> get pointerAxisModifiers =>
      parent.pointerAxisModifiers;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => parent.buildOverscrollIndicator(context, child, details);

  @override
  GestureVelocityTrackerBuilder velocityTrackerBuilder(BuildContext context) =>
      parent.velocityTrackerBuilder(context);

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      WholePixelScrollPhysics(parent: parent.getScrollPhysics(context));

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => keyboardDismissBehavior ?? parent.getKeyboardDismissBehavior(context);
}

/// Marks the scroll views inside one that shows an indicator over the page.
final class const _IndicatorShown({required super.child})
    extends InheritedWidget {
  @override
  bool updateShouldNotify(_IndicatorShown oldWidget) => false;
}

/// Scroll physics that settle a large title out of or fully under the
/// navigation bar ([LargeTitleSnap]): a finger's release that would leave
/// the title partly away springs to the nearer end; content the app moves
/// stays where it is put.
@internal
class const LargeTitleScrollPhysics({
  /// The scroll distance over which the bar's collapsing part (a stacked
  /// search field, then the large title) goes under the row.
  required final double collapseExtent,

  /// Whether a glide that starts now starts at a finger's release.
  required final bool Function() released,
  super.parent,
}) extends ScrollPhysics {
  /// Creates the physics for a bar whose collapsing part is
  /// [collapseExtent] tall.
  this;

  @override
  LargeTitleScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      LargeTitleScrollPhysics(
        collapseExtent: collapseExtent,
        released: released,
        parent: buildParent(ancestor),
      );

  // A scroll view replaces its position when the behavior that holds these
  // physics notifies, which compares them by value: each build makes new
  // physics, and the page's next build must not replace the position.
  @override
  bool operator ==(Object other) =>
      other is LargeTitleScrollPhysics &&
      other.runtimeType == runtimeType &&
      other.collapseExtent == collapseExtent &&
      other.released == released &&
      other.parent == parent;

  @override
  int get hashCode =>
      Object.hash(runtimeType, collapseExtent, released, parent);

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final base = super.createBallisticSimulation(position, velocity);
    if (position.outOfRange || !released()) return base;
    final start = position.minScrollExtent;
    final rest =
        (base == null ? position.pixels : LargeTitleSnap.restOf(base)) - start;
    final snap = LargeTitleSnap.target(rest, collapseExtent);
    if (snap == null) return base;
    return ScrollSpringSimulation(
      LargeTitleSnap.spring,
      position.pixels,
      math.min(start + snap, position.maxScrollExtent),
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}
