import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart'
    show
        GlassPageRoute,
        GlassZoomHost,
        GlassZoomSource,
        glassZoomedPage,
        navigatorRect,
        zoomSourceOf;
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show MotionAnimation;
export 'package:apple_liquid_glass/motion_laws.dart' show FullScreenMotion;

/// Shows a page over the whole screen, sliding up from the bottom, and
/// completes with the result it is closed with.
///
/// UIKit: `present(_:animated:)` with `.fullScreen` (`.overFullScreen` where
/// [opaque] is false) and a `modalTransitionStyle` ([transition]). SwiftUI:
/// `fullScreenCover`. Flutter: a `fullscreenDialog` page route.
///
/// [builder] builds the page, on [GlassColors.systemBackground] unless it
/// paints its own, its text 17 points in the label color unless it sets
/// its own; `Navigator.pop(context, result)` inside it closes the page with
/// a result. The page comes in and leaves as [transition] moves it: by
/// default it slides up over the one below on UIKit's critically damped
/// spring of response 0.344 and back down on the same spring when it
/// closes ([GlassFullScreenTransition.coverVertical]). No touch closes it:
/// Back and `Navigator.pop` do, and so do Escape and a screen reader's
/// dismiss unless `isDismissible` is false, as UIKit's
/// `isModalInPresentation` keeps a presentation up. A `PopScope`
/// in it that vetoes Back or Escape calls `onDismissAttempt`, as
/// `presentationControllerDidAttemptToDismiss` reports a refused
/// dismissal. Android's predictive back slides it down with the gesture.
///
/// With a [source], shown by a [GlassZoomSource], the page zooms out of it
/// instead of [transition], as UIKit's `preferredTransition = .zoom` takes
/// over a presentation's: it grows from the source and zooms back into it
/// as the page of a [GlassPageRoute] with a source does, over the screen
/// below dimmed under [zoomDimmingColor] (black at 15 percent when null).
/// A finger then closes it too, unless `isDismissible` is false or
/// [zoomDismissShouldBegin] answers false: a drag down, a pan from the
/// leading edge or a pinch shrinks the page and lets it go into the source
/// past UIKit's thresholds, and over the page's primary scroll view a swipe
/// down that begins at its top. Back zooms it back without following Android's
/// predictive gesture. A source that shows nowhere when the page is pushed
/// leaves it to [transition]; under Reduce Motion it fades in and out in
/// place.
///
/// Once
/// it covers the screen the page below stops building and painting, as
/// UIKit takes the presenter's view out of the window, and comes back as
/// the page leaves. With [opaque] false, UIKit's `overFullScreen`, the page
/// below stays in the window: it keeps painting under the page, which
/// draws no background of its own then, and takes no input while the page
/// shows. `onDismissed` runs once the page has gone, as SwiftUI's
/// `fullScreenCover(onDismiss:)` does. Screen readers hear it as a route named
/// [semanticLabel], its route named by `routeSettings` as `showDialog`'s
/// is. The [context] needs a [Navigator] above it; with
/// `level` at its default the page covers the whole app, bars and tabs
/// included. [glassFullScreenRoute] is the route it pushes.
///
/// ```dart
/// Future<void> showPlayer(BuildContext context) =>
///     showGlassFullScreen<void>(
///       context: context,
///       builder: (context) => GlassPageScaffold(
///         navigationBar: const GlassNavigationBar(title: Text('Now Playing')),
///         child: const Center(child: Text('Song')),
///       ),
///     );
/// ```
///
/// Fidelity. Fitted to iOS 27.2 simulator frames: the slide, presented and
/// dismissed (presentation passport, "Full-screen slide, frame by frame").
/// NEAR: UIKit cuts it at 0.5 s, about a point short of its end, which this one
/// rests through instead. The zoom out of a source is the pushed page's
/// (navigation pages passport, "Spec - push zoom"), UIKit's one zoom
/// transition for a push and a presentation; NEAR, not measured on a
/// presentation: the screen below dims and stays where it is, where the
/// page below a pushed zoom recedes. Not built: UIKit's `crossDissolve`,
/// `flipHorizontal` and `partialCurl`, not measured.
///
/// See also:
///
///  * [glassFullScreenRoute], the route it pushes.
///  * [GlassFullScreenTransition], how the page comes in.
///  * `showGlassSheet`, a sheet that leaves the page below in sight.
///  * `GlassPageRoute`, a page that slides in from the side.
Future<T?> showGlassFullScreen<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? semanticLabel,
  bool isDismissible = true,
  bool opaque = true,
  GlassFullScreenTransition transition =
      GlassFullScreenTransition.coverVertical,
  MotionSource? source,
  ValueGetter<bool>? zoomDismissShouldBegin,
  Color? zoomDimmingColor,
  VoidCallback? onDismissAttempt,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
  PresentationLevel level = PresentationLevel.window,
}) => showPresentation(
  context,
  glassFullScreenRoute<T>(
    builder: builder,
    semanticLabel: semanticLabel,
    isDismissible: isDismissible,
    opaque: opaque,
    transition: transition,
    source: source,
    zoomDismissShouldBegin: zoomDismissShouldBegin,
    zoomDimmingColor: zoomDimmingColor,
    onDismissAttempt: onDismissAttempt,
    onDismissed: onDismissed,
    routeSettings: routeSettings,
  ),
  level: level,
);

/// The route [showGlassFullScreen] pushes, for a navigator that restores it:
/// build it in the static builder `Navigator.restorablePush` takes, and the
/// page comes back after the app is restarted.
///
/// ```dart
/// @pragma('vm:entry-point')
/// static Route<void> _player(BuildContext context, Object? arguments) =>
///     glassFullScreenRoute<void>(builder: (context) => const Player());
///
/// void play() => Navigator.restorablePush(context, _player);
/// ```
///
/// Its parameters are [showGlassFullScreen]'s; callbacks given in the static
/// builder come back with it, and the page is presented from the navigator
/// it is pushed on. It is a [PageRoute] to `RouteAware` observers and to its
/// neighbours, as [PresentationPageRoute] is.
///
/// See also:
///
///  * [showGlassFullScreen], which pushes it.
///  * `glassSheetRoute`, the route of a sheet.
PresentationPageRoute<T> glassFullScreenRoute<T>({
  required WidgetBuilder builder,
  String? semanticLabel,
  bool isDismissible = true,
  bool opaque = true,
  GlassFullScreenTransition transition =
      GlassFullScreenTransition.coverVertical,
  MotionSource? source,
  ValueGetter<bool>? zoomDismissShouldBegin,
  Color? zoomDimmingColor,
  VoidCallback? onDismissAttempt,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
}) => _FullScreenRoute<T>(
  settings: routeSettings,
  builder: builder,
  semanticLabel: semanticLabel,
  isDismissible: isDismissible,
  opaque: opaque,
  transition: transition,
  source: source,
  zoomDismissShouldBegin: zoomDismissShouldBegin,
  zoomDimmingColor: zoomDimmingColor,
  onDismissAttempt: onDismissAttempt,
  onDismissed: onDismissed,
);

/// How a full-screen page comes in over the screen and leaves it.
///
/// UIKit: `UIModalTransitionStyle`. SwiftUI: none, its `fullScreenCover`
/// slides up. Flutter: `PageTransitionsBuilder`.
///
/// [build] places the page as it stands at its motion's progress
/// ([FullScreenMotion.progress]: 0 out of sight, 1 covering the screen), and
/// the progress runs on [animation] in and out. A transition of the app's
/// own subclasses it, as a `PageTransitionsBuilder` is subclassed:
///
/// ```dart
/// import 'package:apple_liquid_glass/motion.dart';
///
/// class Fade extends GlassFullScreenTransition {
///   const Fade();
///
///   @override
///   Widget build(
///     BuildContext context,
///     FullScreenMotion motion,
///     Widget page,
///   ) => MotionTransition(
///     opacity: motion.select((m) => m.progress.clamp(0.0, 1.0)),
///     child: page,
///   );
/// }
/// ```
///
/// Fidelity. [coverVertical] is fitted to iOS 27.2 simulator frames
/// (presentation passport, "Full-screen slide, frame by frame"). Not built:
/// UIKit's `crossDissolve`, `flipHorizontal` and `partialCurl`, not measured.
///
/// See also:
///
///  * [showGlassFullScreen], which takes it.
///  * [FullScreenMotion], the progress it reads.
@immutable
abstract class const GlassFullScreenTransition() {
  /// Lets a subclass be constant.
  this;

  /// UIKit's `coverVertical`: the page slides up from below the screen, and
  /// back down when it closes, on the sheet's critically damped spring of
  /// response 0.344.
  static const GlassFullScreenTransition coverVertical =
      _CoverVerticalTransition();

  /// Builds [page] as it stands at [motion]'s progress.
  ///
  /// It runs when the page builds, not as the progress moves: what follows
  /// the progress listens to [motion], as a `MotionTransition` over
  /// `motion.select` does.
  Widget build(BuildContext context, FullScreenMotion motion, Widget page);

  /// What the progress runs on as the page comes in and leaves; null takes
  /// [FullScreenMotion]'s, the sheet's spring.
  MotionAnimation? get animation => null;
}

final class const _CoverVerticalTransition() extends GlassFullScreenTransition {
  @override
  Widget build(BuildContext context, FullScreenMotion motion, Widget page) =>
      _CoverVertical(motion: motion, child: page);

  @override
  String toString() => 'GlassFullScreenTransition.coverVertical';
}

class _FullScreenRoute<T>({
  required final WidgetBuilder builder,
  required final bool isDismissible,
  @override required final bool opaque,
  required final GlassFullScreenTransition transition,
  super.settings,
  final String? semanticLabel,
  final MotionSource? source,
  final ValueGetter<bool>? zoomDismissShouldBegin,
  final Color? zoomDimmingColor,
  final VoidCallback? onDismissAttempt,
  final VoidCallback? onDismissed,
}) extends PresentationPageRoute<T> {
  // Fixed when the page is installed, as a zoomed page's is.
  late final bool _zooms = source?.geometry != null;

  // The motion time of the call that presented the page.
  double _presented = 0;

  late final GlassZoomHost _zoomHost = GlassZoomHost(
    route: this,
    source: source!,
    presented: () => _presented,
    dimmingColor: () => zoomDimmingColor,
    dismissShouldBegin: () => zoomDismissShouldBegin?.call() ?? true,
  );

  @override
  void didPresent() {
    super.didPresent();
    _presented = clock.now;
  }

  @override
  late final Presentation<T, Presented> presentation = Presentation(
    motion: (environment) => _zooms
        ? ZoomPageMotion(
            page: navigatorRect(navigator),
            commits: zoomSourceOf(source!)?.preview ?? false,
            clock: environment.clock,
          )
        : FullScreenMotion(
            height: environment.bounds.height,
            openAnimation: transition.animation,
            clock: environment.clock,
          ),
    builder: (context, motion) => GlassPresentationBoundary(
      level: GlassInterfaceLevel.base,
      child: switch (motion) {
        final ZoomPageMotion zoom => glassZoomedPage(
          host: _zoomHost,
          motion: zoom,
          child: _FullScreenPage(builder: builder, filled: opaque),
        ),
        _ => _FullScreenTransition(
          motion: motion as FullScreenMotion,
          transition: transition,
          child: _FullScreenPage(builder: builder, filled: opaque),
        ),
      },
    ),
    source: _zooms ? source : null,
    dismiss: switch ((isDismissible, _zooms)) {
      (false, _) => const DismissPolicy({DismissTrigger.back}),
      (true, false) => const DismissPolicy({
        DismissTrigger.back,
        DismissTrigger.escape,
        DismissTrigger.accessibility,
      }),
      (true, true) => const DismissPolicy({
        DismissTrigger.back,
        DismissTrigger.escape,
        DismissTrigger.accessibility,
        DismissTrigger.interaction,
      }),
    },
    semanticsLabel: semanticLabel,
    semanticsRole: SemanticsRole.dialog,
    onVeto: onDismissAttempt == null ? null : (_) => onDismissAttempt!(),
    onDismissed: onDismissed == null ? null : (_) => onDismissed!(),
  );
}

class const _FullScreenTransition({
  required final FullScreenMotion motion,
  required final GlassFullScreenTransition transition,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      transition.build(context, motion, child);
}

class const _FullScreenPage({
  required final WidgetBuilder builder,
  required final bool filled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final page = GlassOwnBars(child: Builder(builder: builder));
    return filled
        ? GlassGround(
            color: GlassDynamicColor.resolve(
              GlassColors.systemBackground,
              context,
            ),
            child: page,
          )
        // Clear, it still takes the touches the fill took, so a touch on it
        // never reaches the barrier as a tap outside.
        : MetaData(behavior: HitTestBehavior.opaque, child: page);
  }
}

class const _CoverVertical({
  required final FullScreenMotion motion,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_CoverVertical> createState() => _CoverVerticalState();
}

class _CoverVerticalState() extends State<_CoverVertical> {
  double _height = 0;
  double _pixels = 1;
  late MotionSelection<double> _drop = _dropOf();

  MotionSelection<double> _dropOf() {
    final height = _height;
    final pixels = _pixels;
    return widget.motion.select(
      (m) => onDevicePixels((1 - m.progress) * height, pixels),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final height = MediaQuery.sizeOf(context).height;
    final pixels = GlassTraits.of(context).viewPixelRatio;
    if (height == _height && pixels == _pixels) return;
    _height = height;
    _pixels = pixels;
    _drop = _dropOf();
  }

  @override
  Widget build(BuildContext context) =>
      MotionTransition(translateY: _drop, child: widget.child);
}
