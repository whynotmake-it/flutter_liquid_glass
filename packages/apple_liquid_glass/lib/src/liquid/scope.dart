import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/foundation/ambient.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass/src/foundation/tint_adjustment.dart';
import 'package:apple_liquid_glass/src/foundation/traits.dart';
import 'package:apple_liquid_glass/src/liquid/adaptive.dart';
import 'package:apple_liquid_glass/src/liquid/liquid.dart';
import 'package:apple_liquid_glass/src/surfaces/theme_spring.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show
        GlassBarColumnBehavior,
        GlassKeyboardReader,
        GlassThemeData,
        GlassTraitsOverrideData;
export 'package:apple_liquid_glass/motion/animation.dart' show Spring;

/// The root of an app's glass: the traits, theme and renderer of every
/// control below, and the rate the app draws frames at.
///
/// Put one above the app's navigator, usually in `WidgetsApp.builder`, so
/// that alerts, sheets and pages pushed on that navigator sit under it
/// too. [theme] sets the theme: colors, type and the controls' styles;
/// [traits] the traits the app sets over the platform's, such as a dark
/// appearance. [renderer] picks how the glass draws, and an app that lets
/// its users choose passes their choice here; it switches at any time, and
/// the controls keep their state. Awaiting [precacheGlass] before `runApp`
/// lets the default renderer draw its pick for the device from the first
/// glass frame on.
///
/// ```dart
/// void main() {
///   runApp(
///     WidgetsApp(
///       color: const Color(0xFF007AFF),
///       pageRouteBuilder: <T>(settings, builder) =>
///           GlassPageRoute<T>(settings: settings, builder: builder),
///       builder: (context, child) =>
///           GlassScope(child: GlassToaster(child: child!)),
///       home: const Center(child: Text('Hello')),
///     ),
///   );
/// }
/// ```
///
/// It places, from the outside in:
///
///  * a `FrameCadenceScope`, the rate the app draws frames at;
///  * a [GlassPlatformScope], which reads what iOS decides about the window
///    and the accessibility settings Flutter does not report;
///  * a [GlassTraitsOverride] of [traits];
///  * a [GlassTheme] of [theme], which moves to a new [theme] on
///    [themeSpring] as [GlassThemeData.lerp] interpolates (Flutter: the
///    `AnimatedTheme` of `MaterialApp`), and switches at once under the
///    Reduce Motion of the traits above it unless [themeSpring] names a
///    reduced form of its own; while it moves, a widget that
///    reads a part of the theme that differs between the two rebuilds
///    every frame, and at rest the theme is [theme] exactly;
///  * a [GlassRendererScope] of [renderer];
///  * the renderer's own theme (`LiquidGlassTheme`), so that an app's own
///    `liquid_glass_renderer` glass draws under the same traits as the
///    controls: brightness and contrast through `MediaQuery`, the Liquid
///    Glass slider, Reduce Transparency and fake glass while the system
///    prefers that the app reduce its resource usage through the theme
///    this scope and every [GlassTraitsOverride] below it write;
///  * the window's tint, which a presentation that occludes it dims;
///  * the default text and icons: the body style in the label color of the
///    traits.
///
/// An app places itself what shows over its pages: a `GlassToaster` for
/// its toasts, under this scope, as in the example above.
///
/// By default the glass draws with [AdaptiveGlassRenderer]: liquid glass
/// where the device draws it well, fake glass (blurred and lit, without
/// bending) elsewhere and on the web. [FlatGlassRenderer] draws a fill per
/// role with no backdrop reads. Without a `GlassScope` or a
/// [GlassRendererScope] above, controls draw flat, as under
/// [FlatGlassRenderer], with the default [GlassThemeData].
///
/// A subtree takes other traits from a [GlassTraitsOverride], another
/// theme from a [GlassTheme], or another renderer from a
/// [GlassRendererScope].
///
/// Under Reduce Transparency the liquid renderer draws iOS 27's glass for
/// it ([GlassTraits.reduceTransparency]).
class const GlassScope({
  /// The subtree the traits, theme and renderer apply to.
  required final Widget child,

  /// The theme of the controls below.
  final GlassThemeData theme = const GlassThemeData(),

  /// The traits the app sets over the platform's, such as a dark
  /// appearance: a [GlassTraitsOverride] over the whole app.
  final GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),

  /// The renderer that draws the glass below.
  final GlassRenderer renderer = const AdaptiveGlassRenderer(),

  /// The spring the theme moves on when [theme] changes.
  final Spring themeSpring = Spring.smooth,

  /// Whether the iPhone Duo shows its side column; null leaves it to the
  /// other scopes.
  ///
  /// The deepest `GlassScope` that names one decides, and with none the
  /// column is [GlassBarColumnBehavior.disabled]: these widgets lay the Duo
  /// out as an iPhone, with the status bar at the top. Set once a frame is
  /// drawn, since UIKit changes the safe area at once.
  ///
  /// UIKit asks the root view controller, so once a window shows a column
  /// the scope adds `preferredVerticalBarBehavior` to the Flutter view
  /// controller's class at run time. A runner whose own controller subclass
  /// answers it keeps that answer, and this choice is then ignored.
  final GlassBarColumnBehavior? barColumnBehavior,

  /// Reads the software keyboard in place of the platform's; null reads
  /// UIKit's notifications, and its frames where it lets the keyboard be
  /// followed, on iOS.
  ///
  /// A test or a preview gives it a keyboard it moves itself, such as
  /// `GlassTestKeyboard` of `apple_liquid_glass_test`. The outermost
  /// `GlassScope` alone reads one, and reads it once: give it the same
  /// reader in every build.
  final GlassKeyboardReader? keyboardReader,
  super.key,
}) extends StatelessWidget {
  /// Applies [traits], [theme] and [renderer] to [child].
  this;

  @override
  Widget build(BuildContext context) => FrameCadenceScope(
    child: GlassPlatformScopeInternal.configured(
      barColumnBehavior: barColumnBehavior,
      keyboardReader: keyboardReader,
      child: GlassTraitsOverride(
        data: traits,
        child: GlassThemeSpring(
          data: theme,
          spring: themeSpring,
          child: GlassRendererScope(
            renderer: renderer,
            child: Builder(
              builder: (context) => themedLiquidGlass(
                context,
                GlassTraitsCarrier(
                  carry: carryTraitsToLiquidGlass,
                  child: GlassTintAdjustmentInternal.window(
                    child: GlassPlaceStyle(child: child),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<GlassThemeData>('theme', theme))
      ..add(DiagnosticsProperty<GlassTraitsOverrideData>('traits', traits))
      ..add(DiagnosticsProperty<GlassRenderer>('renderer', renderer))
      ..add(DiagnosticsProperty<Spring>('themeSpring', themeSpring))
      ..add(
        EnumProperty<GlassBarColumnBehavior>(
          'barColumnBehavior',
          barColumnBehavior,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassKeyboardReader>(
          'keyboardReader',
          keyboardReader,
          defaultValue: null,
        ),
      );
  }
}
