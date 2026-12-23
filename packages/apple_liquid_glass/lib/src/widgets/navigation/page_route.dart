import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart'
    show GlassSource, GlassSourceContent, GlassSourceScope;
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/motion_laws/navigation_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart'
    show ZoomGlass;
import 'package:apple_liquid_glass/src/raw/scroll_handoff.dart';
import 'package:apple_liquid_glass/src/raw/source.dart'
    show contentUnder, describedUnder;
import 'package:apple_liquid_glass/src/surfaces/container_slot.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/surfaces.dart' show GlassSurface;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/presentation.dart'
    show PresentationPageRoute;
export 'package:apple_liquid_glass/motion/widgets.dart' show MotionSource;

part 'package:apple_liquid_glass/src/widgets/navigation/page_route_card.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/page_route_slide.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/page_route_zoom.dart';

/// An iOS 27 page pushed onto a navigator: it slides in over the page
/// below, which moves aside and dims under it.
///
/// UIKit: `UINavigationController.pushViewController(_:animated:)`.
/// SwiftUI: `NavigationLink`. Flutter: `CupertinoPageRoute`.
///
/// Without a finger the page slides on a critically damped spring of response
/// 0.3, leaving its start at 8.77 widths a second; the page below moves aside
/// by the width less 0.7 of it and dims under black at 10 percent, both with
/// the page's progress; while they move, both pages are cards with the
/// display's corners and the top one casts iOS's light shadow. A finger that
/// drags the page toward the trailing side pops it as UIKit's interactive pop
/// does, from the leading edge (10 percent of the portrait width, 9 on phones
/// 390 points wide or less) after 15 points, or from anywhere else after 30
/// points within UIKit's funnel, so drags and scrolls of the page's own that
/// claim the touch first keep it: the page follows the finger, rubber bands
/// past either end, and on release pops or returns as UIKit predicts from the
/// finger's last speeds, on a spring of response 0.3 and damping 0.85. With
/// Prefer Cross-Fade Transitions, which iOS turns on with Reduce Motion, a push
/// or pop without a finger cross-fades over 0.5 s instead, the page coming in
/// on top; a pop asked during the cross-fade waits for its end, and no finger
/// takes the page meanwhile. A pop asked while the page slides in turns it
/// around where it is, from 8.77 times the share of the width it has left; one
/// asked before the push's first frame, as in the same frame as the push, waits
/// for the push to run in full and then pops the page from rest, the bar
/// changing with each, as iOS queues them. Back, Escape and a screen reader's
/// dismiss pop it through the page's `PopScope`s; a pop asked for while a
/// finger holds the page waits for the release, which then takes the page out.
/// Android's predictive back slides a sliding page with the gesture, as a
/// finger's swipe does, pops it on commit and returns it on cancel. A page
/// whose `PopScope` refuses to pop does not take that gesture, nor a finger's
/// swipe, which then moves nothing and calls none of the `PopScope`'s
/// callbacks.
///
/// The pages of a navigator share one `GlassNavigationBar`, drawn right above
/// the topmost glass page and under every route pushed after it, so alerts,
/// sheets and menus cover it; its capsules stay while the pages move and change
/// into the next page's as UIKit's do. Where one of two pages has no
/// navigation bar, the whole bar slides a width aside with the sliding page
/// instead, as iOS slides a bar a page hides. The page follows the finger one
/// to one. A finger catches a page returning from a pop it let go of where the
/// page is; it does not catch a page that is already leaving, as UIKit's does
/// not: the navigator has popped it by then.
///
/// With a [source], the page zooms out of it instead, as a UIKit page with
/// `preferredTransition = .zoom` does: it grows from the source's frame to the
/// screen, center and width on a critically damped spring of response 0.317 and
/// height on one of response 0.406, damping 0.925, while the source's look
/// crossfades into it and the page underneath dims 15 percent under the growing
/// card's shadow and recedes about its center, by 34.67 points of its width (to
/// 0.8 of its size at most); popped, it shrinks back into the source on UIKit's
/// zoom-out spring. Under Reduce Motion a push or pop without a finger fades
/// the page in and out in place instead, and the source stays shown. A drag
/// within 22.5 degrees of down, or toward the trailing side from level to 22.5
/// degrees down (as on iOS 27), shrinks the page under the finger after 13.5
/// points, and a release pops it into the source when its travel along the
/// drag, less UIKit's 10 point slop, plus 0.099 s of its release speed (the pan
/// velocity: the last two moves, weighed 0.2 and 0.8) passes 150 points, as on
/// iOS; short of that it returns. A drag from the leading edge takes the page
/// as the interactive pop takes a sliding one, with no cones, and pops it past
/// 200 points measured from where it began. Two fingers that pinch in shrink
/// the page about the point between them, rubber banded under a quarter of its
/// size and over its full size, and pop it when released under half its size or
/// 200 points lower. Over a scroll view the scroll view takes a swipe along
/// its axis; a swipe down that begins with a vertical one at its top
/// shrinks the page instead, from where the scroll view took the touch (18
/// points in, where UIKit's swipe counts from 10), as UIKit refuses the
/// zoom's swipe only while its tracked scroll view can scroll toward its
/// top. That scroll view is the page's primary one: one with a controller
/// of its own keeps its swipes, as does one on a desktop platform, where a
/// scroll view takes the primary controller only when `primary` is true.
/// The source hides while the page shows. Without an attached source
/// the page slides.
///
/// To assistive technology the page is a route of its own, as a
/// `CupertinoPageRoute`'s page is, named by [title], which screen readers
/// announce as it opens.
///
/// Fidelity. Fitted to iPhone 16 Pro frames: the push and pop springs, the
/// parallax, the card and the dim, and the zoom's springs (navigation pages
/// passport, "Push/pop and edge swipe", "The card and the dim" and "Push
/// zoom"). Measured: the swipe's edge region, slop, angles and release rule
/// (navigation pages passport, "Push/pop and edge swipe" and "Edge swipe
/// recognition"), the cross-fade under Prefer Cross-Fade Transitions (liquid
/// morph transitions passport, "Spec"), and the zoom's drag, pinch and release
/// rules (navigation pages passport, "Zoom interactive dismiss"). NEAR: a
/// scroll view's swipe counts from 18 points, and a horizontal one at its
/// leading edge keeps a swipe toward the trailing side. Not ported: iOS's
/// pinch also turns the page.
///
/// See also:
///
///  * [GlassZoomSource], the widget the page can zoom out of.
///  * `showGlassFullScreen`, a page that slides up over the screen.
///  * `showGlassSheet`, a sheet over the page.
class GlassPageRoute<T>({
  /// Builds the page.
  required final WidgetBuilder builder,

  /// The page's name: what screen readers announce as it opens, and what
  /// the back button of a page above shows when this page's navigation bar
  /// has no text title (Flutter: `CupertinoPageRoute.title`).
  final String? title,

  /// The source the page zooms out of and back into, shown by a
  /// [GlassZoomSource], or a `GlassBarButton.zoomSource`, or null for a page
  /// that slides in.
  final MotionSource? source,

  /// Asked as a finger's drag or a pinch would start to shrink a zoomed page;
  /// false keeps the page where it is, as UIKit's
  /// `ZoomOptions.interactiveDismissShouldBegin` does.
  ///
  /// Null lets every such gesture begin.
  final ValueGetter<bool>? zoomDismissShouldBegin,

  /// The dim over the page underneath a zoomed page at full strength, as
  /// UIKit's `ZoomOptions.dimmingColor`; null for black at 15 percent.
  ///
  /// Measured on an iPhone 16 Pro (navigation pages passport, "Push zoom").
  final Color? zoomDimmingColor,
  super.settings,

  /// Whether the page takes the focus when it is pushed; null follows the
  /// navigator's `requestFocus`.
  super.requestFocus,

  /// What Tab does past the page's last focusable widget and Shift-Tab
  /// before its first; null follows the navigator's.
  super.traversalEdgeBehavior,

  /// What the arrow keys do at the page's edges; null follows the
  /// navigator's.
  super.directionalTraversalEdgeBehavior,
}) extends PresentationPageRoute<T> {
  /// Creates a page [builder] builds, zooming out of [source] when given.
  this;

  // Fixed when the page is installed, so the page and the route agree on
  // its transition for its whole life.
  late final bool _zooms = source?.geometry != null;

  late final PageMotion _motion = _zooms
      ? ZoomPageMotion(
          page: _navigatorRect(),
          commits: zoomSourceOf(source!)?.preview ?? false,
          clock: clock,
        )
      : PageSlideMotion(clock: clock);
  late final MotionSelection<double> _progress = _motion.select(
    (m) => m.progress,
  );
  late final MotionSelection<PageFadeOpacity?> _fade = _motion.select(
    (m) => m.crossFade,
  );
  late final MotionSelection<double> _recede = _motion.select(
    (m) => m.recede,
  );

  @override
  Presentation<T, Presented> get presentation => _presentation;

  late final Presentation<T, Presented> _presentation =
      Presentation<T, PageMotion>(
        motion: (_) => _motion,
        builder: (context, motion) => motion is ZoomPageMotion
            ? _Zoom(
                host: _zoomHost,
                motion: motion,
                child: Builder(builder: builder),
              )
            : _Slide(
                route: this,
                motion: motion as PageSlideMotion,
                child: Builder(builder: builder),
              ),
        source: _zooms ? source : null,
        dismiss: DismissPolicy.allButOutside,
        semanticsLabel: title,
      );

  // The motion time of the call that presented the page.
  double _presented = 0;

  // The page above this one, whose progress moves and dims this one, or
  // makes it recede when the page above zooms.
  final _cover = ValueNotifier<GlassPageRoute<Object?>?>(null);
  GlassPageRoute<Object?>? _below;

  late final GlassPageBarLink _bar;
  bool _presenting = false;

  // The time of the finger's lift that committed a swipe's pop.
  double? _lifted;

  Rect _navigatorRect() => navigatorRect(navigator);

  @override
  void install() {
    _bar = GlassBarHost.of(
      navigator!,
    ).attach(this, presence: _progress, title: title, slides: !_zooms);
    super.install();
  }

  @override
  void didPresent() {
    super.didPresent();
    _presented = _motion.clock.now;
    _presenting = true;
  }

  // Another glass page below follows this page's progress itself, from the
  // push on; any other page below gets it from the navigator, which hands
  // it over once this page rests.
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _zooms
      ? null
      : (context, animation, secondaryAnimation, allowSnapshotting, child) =>
            ModalRoute.of(context) is GlassPageRoute
            ? null
            : _Card(
                presence: _progress,
                fade: _fade,
                top: false,
                child: child,
              );

  @override
  void didChangePrevious(Route<Object?>? previousRoute) {
    super.didChangePrevious(previousRoute);
    _uncover();
    if (previousRoute is GlassPageRoute) {
      _below = previousRoute;
      previousRoute._cover.value = this;
    }
    final below = previousRoute is GlassPageRoute ? previousRoute._bar : null;
    if (_presenting) {
      _presenting = false;
      _bar.host.presented(
        _bar,
        below: below,
        current: isCurrent,
        animated: animation?.status == AnimationStatus.forward,
        time: _presented,
        crossFades: _crossFades,
      );
    } else {
      _bar.host.previousChanged(
        _bar,
        below: below,
        time: _motion.clock.now,
      );
    }
  }

  @override
  void didChangeNext(Route<Object?>? nextRoute) {
    super.didChangeNext(nextRoute);
    _bar.host.coveredChanged(
      _bar,
      covered: nextRoute is PageRoute && nextRoute is! GlassPageRoute,
    );
  }

  @override
  void didPopNext(Route<Object?> nextRoute) {
    super.didPopNext(nextRoute);
    if (nextRoute is! GlassPageRoute) _bar.host.revealed(_bar);
  }

  @override
  void beginInteraction() {
    super.beginInteraction();
    _bar.host.swipeStarted(_bar);
  }

  @override
  void endInteraction() {
    super.endInteraction();
    _bar.host.swipeEnded(_bar);
  }

  void _uncover() {
    final below = _below;
    if (below != null && identical(below._cover.value, this)) {
      below._cover.value = null;
    }
    _below = null;
  }

  @override
  void didFinish(T? result) {
    _uncover();
    _bar.host.finished(_bar);
    super.didFinish(result);
  }

  @override
  void dispose() {
    _uncover();
    if (_cover.value case final above? when identical(above._below, this)) {
      above._below = null;
    }
    _bar.host.detach(_bar);
    _motion.onDeferredLeave = null;
    _cover.dispose();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context) =>
      GlassBarSlot(link: _bar, child: super.buildContent(context));

  // Whether the page cross-fades instead of sliding: under Prefer
  // Cross-Fade Transitions, unless an edge swipe slides it.
  bool get _crossFades => switch (_motion) {
    final PageSlideMotion slide => slide.crossFades,
    _ => false,
  };

  @override
  bool leave(DismissTrigger trigger) {
    final lifted = trigger == DismissTrigger.interaction ? _lifted : null;
    _lifted = null;
    final left = super.leave(trigger);
    if (!left) return false;
    final crossFades = lifted == null && _crossFades;
    if (_motion.awaitsStart) {
      // A pop before the push's first frame waits for the push to run in
      // full, and the bar's change with it.
      _motion.onDeferredLeave = (t) =>
          _bar.host.leaving(_bar, time: t, crossFades: crossFades);
    } else {
      _bar.host.leaving(
        _bar,
        time: lifted ?? _motion.clock.now,
        crossFades: crossFades,
      );
    }
    return true;
  }

  VoidCallback _startAfterFirstFrame() =>
      _startOnFirstFrame(_motion, () => _presented);

  late final GlassZoomHost _zoomHost = GlassZoomHost(
    route: this,
    source: source!,
    presented: () => _presented,
    dimmingColor: () => zoomDimmingColor,
    dismissShouldBegin: () => zoomDismissShouldBegin?.call() ?? true,
    released: (t) => _lifted = t,
  );
}

// Starts [motion]'s transition from the time it counts from, the call
// [presented] gives read at the page's first frame: the clock runs the
// start at that frame's time in the next frame, before the motion steps.
VoidCallback _startOnFirstFrame(
  PageMotion motion,
  ValueGetter<double> presented,
) {
  final clock = motion.clock;
  return clock.schedule(clock.now, (firstFrame) {
    if (!motion.awaitsStart) return;
    motion.start(
      PageMotion.transitionOrigin(
        call: presented(),
        firstFrame: firstFrame,
        framePeriod: clock.framePeriod,
      ),
    );
  });
}

/// Where [navigator] stands on the screen, in global coordinates; empty
/// before it is laid out.
@internal
Rect navigatorRect(NavigatorState? navigator) {
  final box = navigator?.context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return Rect.zero;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// What a page that zooms out of its source asks of the route that shows
/// it: a [GlassPageRoute]'s, or a full-screen presentation's.
@internal
final class GlassZoomHost({
  /// The route that shows the page; a drag that lets the page go dismisses
  /// it as [DismissTrigger.interaction].
  required final PresentationRouteMixin<Object?> route,

  /// The source the page zooms out of and back into.
  required final MotionSource source,

  /// The time of the call that presented the page, which its zoom counts
  /// from.
  required final ValueGetter<double> presented,

  /// The dim over what lies under the page at full strength, as the route
  /// has it now; null for black at 15 percent.
  required final ValueGetter<Color?> dimmingColor,

  /// Asked as a drag or a pinch would start to shrink the page: whether it
  /// may.
  required final ValueGetter<bool> dismissShouldBegin,

  /// Hears the time a finger let the page go to dismiss it.
  final ValueSetter<double>? released,
}) {
  /// Describes the route of a zoomed page.
  this;
}

/// The page [child] of [host]'s route, zoomed out of its source on
/// [motion] as a [GlassPageRoute] with a source zooms its page: the
/// container, the source's look, the dim, and the drag and pinch that
/// shrink the page back.
@internal
Widget glassZoomedPage({
  required GlassZoomHost host,
  required ZoomPageMotion motion,
  required Widget child,
}) => _Zoom(host: host, motion: motion, child: child);

// What each source was last shown as: what it shows, its corners and
// whether it is a preview, and the state of the GlassZoomSource that built
// it, null for a look a control gave ([giveZoomLook]).
final _zoomSources =
    Expando<({GlassZoomSource look, _GlassZoomSourceState? state})>(
      'GlassZoomSource',
    );

/// The [GlassZoomSource] last built for [source], or the look a control that
/// shows [source] itself last gave it ([giveZoomLook]); null if neither:
/// what a presentation zooming out of [source] draws while the source's
/// look crossfades into it ([GlassZoomSource.child]), and whether it commits
/// out of a preview ([GlassZoomSource.preview]).
///
/// A source keeps its last look after its [GlassZoomSource] leaves the tree.
@internal
GlassZoomSource? zoomSourceOf(MotionSource source) =>
    _zoomSources[source]?.look;

/// Gives [source] [look]: what a presentation zooming out of [source] draws
/// while the source's look crossfades into it, where the control that shows
/// [source] draws it itself rather than around a [GlassZoomSource], as a
/// bar draws the capsule of a `GlassBarButton.zoomSource`. A build gives it,
/// as a [GlassZoomSource] does.
@internal
void giveZoomLook(MotionSource source, Widget look) => _zoomSources[source] = (
  look: GlassZoomSource(source: source, child: look),
  state: null,
);

/// Whether [source] shows a glass control that is the source itself, as a
/// `GlassButton` given as one is: a presentation zooming out of [source]
/// then grows out of its glass ([zoomGlassOf]). A build may ask: it reads
/// no element below the source.
@internal
bool zoomsFromGlass(MotionSource source) => _glassBodyOf(source) != null;

// The glass control [source] shows: a body its [GlassSource] describes,
// with glass ([GlassSurface]) around what it draws on it
// ([GlassSourceContent]), that holds the source's center and covers at
// least half its width and height, so that a small control inside a larger
// source, as a button on a card, leaves the source a card. Read from what
// the control registered as it built, and upward from its content.
({GlassSource body, Element content, Rect outer, Rect inner})? _glassBodyOf(
  MotionSource source,
) {
  final state = _zoomSources[source]?.state;
  final outer = source.geometry?.rect;
  if (state == null || !state.mounted || outer == null) return null;
  return _glassBodyIn(state._body, outer);
}

// [_glassBodyOf] for the source that stands at [outer] on the screen, whose
// glass control shows [shown].
({GlassSource body, Element content, Rect outer, Rect inner})? _glassBodyIn(
  MotionSource shown,
  Rect outer,
) {
  final body = describedUnder(shown);
  final content = contentUnder(shown);
  final inner = shown.geometry?.rect;
  if (body == null || content == null || inner == null) return null;
  if (!inner.contains(outer.center) ||
      inner.width * 2 < outer.width ||
      inner.height * 2 < outer.height) {
    return null;
  }
  var glass = false;
  var inBody = false;
  content.visitAncestorElements((element) {
    if (identical(element, body)) {
      inBody = true;
      return false;
    }
    if (element.widget is GlassSurface) glass = true;
    return true;
  });
  if (!glass || !inBody) return null;
  return (
    body: body.widget as GlassSource,
    content: content,
    outer: outer,
    inner: inner,
  );
}

/// The glass of what [source] shows now, where it is a glass control that
/// is the source ([zoomsFromGlass]): the body's place in the source and its
/// look, and what the control draws on its glass ([GlassSourceContent]),
/// live; null for a source of no glass of its own, or one not on the
/// screen. A build may ask, as [zoomsFromGlass].
@internal
({ZoomGlass glass, ValueGetter<RenderBox?> content})? zoomGlassOf(
  MotionSource source,
) {
  final found = _glassBodyOf(source);
  if (found == null) return null;
  final (:body, :content, :outer, :inner) = found;
  final description = body.description;
  final shape = description.shape;
  return (
    glass: ZoomGlass(
      insets: EdgeInsets.fromLTRB(
        inner.left - outer.left,
        inner.top - outer.top,
        outer.right - inner.right,
        outer.bottom - inner.bottom,
      ),
      radius: shape == LiquidRoundedSuperellipse.capsule
          ? null
          : glassCornerRadii(shape, inner.size).top,
      tint: description.tint,
    ),
    content: () {
      final box = content.renderObject;
      return box is RenderBox && box.attached && box.hasSize ? box : null;
    },
  );
}

/// The widget a [GlassPageRoute] or a sheet with a [source] grows out of
/// when it is shown and lands in when it goes (`showGlassSheet`).
///
/// UIKit: the `sourceViewProvider` of `.zoom`. SwiftUI:
/// `matchedTransitionSource(id:in:)`.
///
/// The source hides from the frame its page is pushed in until the page
/// has gone, as UIKit hides a zoom transition's source view, and stays
/// tappable meanwhile; the zoom draws [child] while it crossfades into the
/// page.
///
/// A glass control as [child], as a `GlassButton`, presses and lifts as it
/// always does. The zoom starts from its corners and lands in them, and a
/// sheet shown from it grows out of its glass (`showGlassSheet`).
///
/// For a source with round corners, put the clip around this widget and give
/// its radius as [borderRadius]. The zoom stretches [child] over the growing
/// page, so a clip inside [child] would show its own corners stretched.
///
/// See also:
///
///  * [GlassPageRoute], which grows out of it.
///  * [Hero], which flies a widget from one route to the next.
class const GlassZoomSource({
  /// The source the page is pushed or the sheet shown with.
  required final MotionSource source,

  /// The widget the page grows out of and lands in; the zoom draws it
  /// while it crossfades into the page.
  required final Widget child,

  /// The source's corners, which the zoom's corners turn from into the
  /// display's; a glass control as [child] gives its own in their place.
  final BorderRadius borderRadius = BorderRadius.zero,

  /// Whether [child] is a context menu's lifted preview, which a page
  /// pushed with [source] commits out of as UIKit commits a tapped preview:
  /// the preview fills the growing container and fades out over its first
  /// 0.14 s while the screen behind gives way to the page's background, in
  /// place of the zoom's crossfade and dim. `GlassContextMenu` marks its
  /// own preview; an app's own preview marks it here.
  final bool preview = false,
  super.key,
}) extends StatefulWidget {
  /// Marks [child] as the [source] of a page.
  this;

  @override
  State<GlassZoomSource> createState() => _GlassZoomSourceState();
}

class _GlassZoomSourceState() extends State<GlassZoomSource> {
  // The box of the glass body a glass control in the source describes.
  final _body = MotionSource(debugLabel: 'GlassZoomSource');

  // The corners of the glass control the source is, at the source's size.
  BorderRadius? _glassCorners(RenderBox box) {
    final at = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    final glass = _glassBodyIn(_body, at)?.body.description;
    if (glass == null) return null;
    final radii = glassCornerRadii(glass.shape, box.size);
    return BorderRadius.vertical(
      top: Radius.circular(radii.top),
      bottom: Radius.circular(radii.bottom),
    );
  }

  @override
  Widget build(BuildContext context) {
    _zoomSources[widget.source] = (look: widget, state: this);
    return MotionSourceBox(
      source: widget.source,
      borderRadius: widget.borderRadius,
      measureBorderRadius: _glassCorners,
      child: GlassSourceScope(
        source: _body,
        presses: false,
        child: widget.child,
      ),
    );
  }
}

/// A page of a navigator's page list: an iOS 27 page that slides in, or
/// zooms out of a [source], as a [GlassPageRoute] does.
///
/// Flutter: `CupertinoPage`. UIKit: a view controller in a navigation
/// controller's `viewControllers`.
///
/// ```dart
/// Navigator(
///   pages: [
///     const GlassPage(key: ValueKey('inbox'), child: Inbox()),
///     if (open case final message?)
///       GlassPage(
///         key: ValueKey(message),
///         title: message.subject,
///         child: MessageView(message),
///       ),
///   ],
///   onDidRemovePage: (page) => setState(() => open = null),
/// )
/// ```
///
/// A page of an equal key in a later page list updates the route it made:
/// the route then shows the new page's [child], and its zoom reads the new
/// [zoomDismissShouldBegin] and [zoomDimmingColor]. The route keeps the
/// [title], the [source] and the focus flags of the page that made it, as
/// its transition and its name to screen readers are fixed when it is
/// pushed.
final class const GlassPage<T>({
  /// What the page shows.
  required final Widget child,

  /// The page's name ([GlassPageRoute.title]).
  final String? title,

  /// The source the page zooms out of and back into
  /// ([GlassPageRoute.source]), or null for a page that slides in.
  final MotionSource? source,

  /// Asked as a gesture would start to shrink a zoomed page
  /// ([GlassPageRoute.zoomDismissShouldBegin]).
  final ValueGetter<bool>? zoomDismissShouldBegin,

  /// The dim over the page underneath a zoomed page
  /// ([GlassPageRoute.zoomDimmingColor]).
  final Color? zoomDimmingColor,

  /// Whether the page takes the focus when it is pushed
  /// ([GlassPageRoute.requestFocus]).
  final bool? requestFocus,

  /// What Tab does at the page's edges
  /// ([GlassPageRoute.traversalEdgeBehavior]).
  final TraversalEdgeBehavior? traversalEdgeBehavior,

  /// What the arrow keys do at the page's edges
  /// ([GlassPageRoute.directionalTraversalEdgeBehavior]).
  final TraversalEdgeBehavior? directionalTraversalEdgeBehavior,
  super.key,
  super.name,
  super.arguments,
  super.restorationId,
}) extends Page<T> {
  /// Creates a page showing [child].
  this;

  @override
  Route<T> createRoute(BuildContext context) => _GlassPageRoute<T>(this);
}

/// A [GlassPage] under another key, for an owner of page lists.
@internal
extension GlassPageKeyed<T> on GlassPage<T> {
  /// This page under [key]: the same page to its route, which a [Navigator]
  /// tells from this one by the key.
  GlassPage<T> keyed(LocalKey key) => GlassPage<T>(
    key: key,
    name: name,
    arguments: arguments,
    restorationId: restorationId,
    title: title,
    source: source,
    zoomDismissShouldBegin: zoomDismissShouldBegin,
    zoomDimmingColor: zoomDimmingColor,
    requestFocus: requestFocus,
    traversalEdgeBehavior: traversalEdgeBehavior,
    directionalTraversalEdgeBehavior: directionalTraversalEdgeBehavior,
    child: child,
  );
}

// The route a GlassPage makes: it reads its child and its zoom options from
// its current page.
final class _GlassPageRoute<T>(GlassPage<T> page) extends GlassPageRoute<T> {
  this
    : super(
        settings: page,
        builder: _childOf,
        title: page.title,
        source: page.source,
        requestFocus: page.requestFocus,
        traversalEdgeBehavior: page.traversalEdgeBehavior,
        directionalTraversalEdgeBehavior: page.directionalTraversalEdgeBehavior,
      );

  static Widget _childOf(BuildContext context) {
    final page = ModalRoute.settingsOf(context)! as GlassPage<Object?>;
    final wrap = context.dependOnInheritedWidgetOfExactType<GlassPageWrap>();
    return wrap == null ? page.child : wrap.wrap(context, page, page.child);
  }

  GlassPage<T> get _page => settings as GlassPage<T>;

  @override
  ValueGetter<bool>? get zoomDismissShouldBegin => _page.zoomDismissShouldBegin;

  @override
  Color? get zoomDimmingColor => _page.zoomDimmingColor;
}

/// Wraps the child of every [GlassPage] below it, as an owner of page
/// lists does to give each page what it needs around it.
@internal
final class const GlassPageWrap({
  /// Wraps a page's child.
  required final Widget Function(
    BuildContext context,
    GlassPage<Object?> page,
    Widget child,
  )
  wrap,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Wraps the children of the pages below.
  this;

  @override
  bool updateShouldNotify(GlassPageWrap oldWidget) =>
      !identical(wrap, oldWidget.wrap);
}
