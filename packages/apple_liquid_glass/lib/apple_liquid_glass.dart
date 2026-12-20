/// iOS 27 Liquid Glass controls, bars and presentations for Flutter, with
/// UIKit's measured motion.
///
/// This library is the one import for an app, as Flutter's `material.dart`
/// is: it exports the app's part of `motion.dart`, every other library below
/// but `motion_laws.dart`, and, through `foundation.dart`, the glass renderer's
/// shapes and fields, which the controls take.
///
/// ## Where to start
///
/// Put a `GlassScope` at the root of the app, then use the widgets:
///
/// ```dart
/// WidgetsApp(
///   color: const Color(0xFF007AFF),
///   pageRouteBuilder: <T>(settings, builder) =>
///       GlassPageRoute<T>(settings: settings, builder: builder),
///   builder: (context, child) => GlassScope(child: child!),
///   home: const HomePage(),
/// )
/// ```
///
/// The scope holds the theme and the renderer, which by default draws liquid
/// glass where the device draws it well and fake glass elsewhere and on the
/// web. A `GlassRendererScope` picks another one: `LiquidGlassRenderer`,
/// `FakeGlassRenderer`, `FlatGlassRenderer`, `AdaptiveGlassRenderer` or the
/// app's own. Without a scope, controls draw flat.
///
/// A page is a `GlassPageScaffold` with its bars, an app of tabs a
/// `GlassTabScaffold`, and a sheet, an alert or a popover comes from its
/// `showGlass*` function.
///
/// The scope's `GlassThemeData` themes the app: the accent, the font, a
/// text style per text role, the label colors and each control's style.
/// Light and dark are traits a `GlassTraitsOverride` sets, not theme.
///
/// The words the widgets say to assistive technology are
/// `GlassLocalizations`, in English unless the app lists a
/// `LocalizationsDelegate<GlassLocalizations>` of its own in
/// `localizationsDelegates`, as it lists Flutter's.
///
/// ## The libraries
///
/// Lowest first: none depends on one listed after it. A package that builds
/// on one layer imports that layer's library alone.
///
///  * `motion.dart`, with its parts under `motion/`: the motion, input and
///    overlays every widget moves by, on Flutter alone. This library shows
///    the app's part: springs, `MotionValue` and `withSpring`,
///    `MotionTransition` and `MotionLayout`, `VisibleTickerMode`, the
///    presentation routes and `MotionHapticScope`. The rest is imported by
///    name.
///  * `foundation.dart`: the iOS design language as values: colours, type,
///    the theme, the traits and the environment, the values that describe a
///    body of glass, and the values an app hands the controls (a sheet's
///    detents, the controls' metrics).
///  * `motion_laws.dart`: the measured laws of iOS motion as pure classes, for
///    the author of a component that moves as iOS does and for tests. This
///    library leaves it out: import it on its own.
///  * `surfaces.dart`: `GlassSurface`, a body of glass of your own, and
///    `GlassRenderer`, the seam a renderer implements.
///  * `liquid.dart`: the glass renderers and `GlassScope`, the only layer
///    that draws with `liquid_glass_renderer`.
///  * `raw.dart`: the behaviour of the controls with no look, for a design
///    system of your own.
///  * `widgets.dart`: the finished iOS controls, bars and presentations.
///
/// An app's tests take `WidgetTester` actions on these widgets from the
/// `apple_liquid_glass_test` package.
library;

export 'foundation.dart';
export 'liquid.dart';
export 'motion.dart'
    show
        AdjustRange,
        LayoutPlanner,
        MotionAnimation,
        MotionClock,
        MotionClockScope,
        MotionHapticScope,
        MotionLayout,
        MotionNamespace,
        MotionScroll,
        MotionSelection,
        MotionSource,
        MotionSourceBox,
        MotionTraits,
        MotionTraitsOverride,
        MotionTransition,
        MotionValue,
        MotionValueAnimation,
        PointerFollower,
        PresenceStatus,
        PresentationLevel,
        PresentationPageRoute,
        PresentationRoute,
        PressReach,
        Projection,
        RenderMotionFollowMixin,
        Spring,
        ValueCommand,
        VisibleTickerMode,
        debugWarnWastedFrames,
        withAnimation,
        withSpring,
        withoutAnimation;
export 'raw.dart';
export 'surfaces.dart';
export 'widgets.dart';
