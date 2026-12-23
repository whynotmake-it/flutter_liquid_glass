import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/foundation/ambient.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// How far forward an interface sits.
///
/// A presentation's `GlassPresentationBoundary` writes it for its content;
/// a `GlassTraitsOverride` sets it for any other subtree.
///
/// UIKit: `UIUserInterfaceLevel`.
enum GlassInterfaceLevel() {
  /// The app's own pages.
  base,

  /// Content presented over them.
  elevated,
}

/// The traits glass widgets resolve their looks against: appearance,
/// contrast and the accessibility settings.
///
/// UIKit: `UITraitCollection`. Flutter: the accessibility fields of
/// `MediaQueryData`.
///
/// [GlassTraits.of] reads brightness, contrast, Bold Text and On/Off Labels
/// from `MediaQuery`; the pixel ratio from the view; Reduce Motion and
/// Prefer Cross-Fade from `MotionTraitsOverride.of`; the interface
/// level and the other settings Flutter does not report from the nearest
/// `GlassTraitsOverride`, then, for the settings, from what a
/// `GlassPlatformScope` reads. A
/// `GlassTraitsOverride` writes each trait it sets to that carrier.
///
/// See also:
///
///  * [GlassTraitsOverride], which sets them for a subtree.
///  * [GlassPlatformScope], which reads those on iOS, macOS and Windows.
///  * `MotionTraits`, the traits of motion.
@immutable
final class const GlassTraits({
  /// Light or dark.
  final Brightness brightness = Brightness.light,

  /// Whether the content is presented over other content.
  final GlassInterfaceLevel interfaceLevel = GlassInterfaceLevel.base,

  /// Increase Contrast (iOS) or high contrast text (Android).
  final bool highContrast = false,

  /// Bold Text.
  final bool boldText = false,

  /// On/Off Labels: a switch marks its state with a bar or a ring.
  final bool onOffSwitchLabels = false,

  /// Reduce Motion.
  final bool reduceMotion = false,

  /// Reduce Transparency: the liquid renderer draws iOS 27's glass for it
  /// (`LiquidGlassThemeData.reduceTransparency`: no refraction, a wide blur,
  /// a nearly flat face), a lifted lens keeps its glass without its bend,
  /// and a scroll edge covers its bar with the background over a hairline.
  final bool reduceTransparency = false,

  /// Prefer Cross-Fade Transitions, which iOS offers with Reduce Motion: pages
  /// cross-fade instead of sliding.
  ///
  /// On only with [reduceMotion], and following it where nothing reports the
  /// setting: `MotionTraits.prefersCrossFade`, which the motions
  /// read.
  final bool prefersCrossFade = false,

  /// Show Borders: glass surfaces draw a hairline around their bodies, an
  /// unmeasured stand-in for iOS's (the label color at 35 percent, one
  /// point).
  final bool showBorders = false,

  /// Reduce Highlighting Effects: a pressed glass surface keeps its flex and
  /// lift but raises no glow under the finger, as iOS skips the glows of a
  /// glass press.
  ///
  /// UIKit: `AccessibilitySettings.isReduceHighlightingEffectsEnabled`
  /// (iOS 26.4).
  final bool reduceHighlighting = false,

  /// Where the Liquid Glass slider of iOS 27 (Settings, Appearance) stands,
  /// from 0 (Clear) to 1 (Tinted): the liquid renderer's glass takes its
  /// wash and blur from it (`LiquidGlassThemeData.sliderPosition`).
  ///
  /// iOS tells the slider only through symbols UIKit does not declare. An app
  /// that would rather not name them in its binary, as App Review may ask,
  /// opts out in its own pubspec:
  ///
  /// ```yaml
  /// hooks:
  ///   user_defines:
  ///     apple_liquid_glass:
  ///       liquid_glass_slider: false
  /// ```
  ///
  /// It then stays 0 and [GlassPlatformSettings.glassSliderPosition] is
  /// null.
  final double glassSliderPosition = 0,

  /// Whether the system prefers that the app scale back resource-intensive
  /// work, such as live effects: `AdaptiveGlassRenderer` draws its
  /// fallback while it is on.
  ///
  /// UIKit: `UITraitCollection.systemPrefersReducedResourceUsage` (iOS 27).
  final bool prefersReducedResourceUsage = false,

  /// The device pixels per logical pixel of the view the glass draws into:
  /// the view's own ratio, not a `MediaQuery`'s; 1 outside a view.
  final double viewPixelRatio = 1,
}) {
  /// Creates traits; the defaults are the light appearance with no
  /// accessibility setting on.
  this;

  /// The traits at [context].
  factory GlassTraits.of(BuildContext context) {
    final overrides = context
        .dependOnInheritedWidgetOfExactType<_GlassTraitsScope>();
    final platform = GlassPlatformSettings.maybeOf(context);
    final settings =
        overrides?.settings.merge(platform) ??
        platform ??
        GlassPlatformSettings.none;
    final motion = MotionTraitsOverride.of(context);
    return GlassTraits(
      brightness:
          MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light,
      interfaceLevel: overrides?.interfaceLevel ?? GlassInterfaceLevel.base,
      highContrast: MediaQuery.maybeHighContrastOf(context) ?? false,
      boldText: MediaQuery.maybeBoldTextOf(context) ?? false,
      onOffSwitchLabels: MediaQuery.maybeOnOffSwitchLabelsOf(context) ?? false,
      reduceMotion: motion.reduceMotion,
      reduceTransparency: settings.reduceTransparency ?? false,
      prefersCrossFade: motion.prefersCrossFade,
      showBorders: settings.showBorders ?? false,
      reduceHighlighting: settings.reduceHighlighting ?? false,
      glassSliderPosition: (settings.glassSliderPosition ?? 0).clamp(0.0, 1.0),
      prefersReducedResourceUsage:
          settings.prefersReducedResourceUsage ?? false,
      viewPixelRatio: _viewPixelRatioOf(context),
    );
  }

  // The view's own ratio, read again when the view's metrics change, which
  // the nearest MediaQuery reports.
  static double _viewPixelRatioOf(BuildContext context) {
    MediaQuery.maybeDevicePixelRatioOf(context);
    return View.maybeOf(context)?.devicePixelRatio ?? 1;
  }

  @override
  bool operator ==(Object other) =>
      other is GlassTraits &&
      other.brightness == brightness &&
      other.interfaceLevel == interfaceLevel &&
      other.highContrast == highContrast &&
      other.boldText == boldText &&
      other.onOffSwitchLabels == onOffSwitchLabels &&
      other.reduceMotion == reduceMotion &&
      other.reduceTransparency == reduceTransparency &&
      other.prefersCrossFade == prefersCrossFade &&
      other.showBorders == showBorders &&
      other.reduceHighlighting == reduceHighlighting &&
      other.glassSliderPosition == glassSliderPosition &&
      other.prefersReducedResourceUsage == prefersReducedResourceUsage &&
      other.viewPixelRatio == viewPixelRatio;

  @override
  int get hashCode => Object.hash(
    brightness,
    interfaceLevel,
    highContrast,
    boldText,
    onOffSwitchLabels,
    reduceMotion,
    reduceTransparency,
    prefersCrossFade,
    showBorders,
    reduceHighlighting,
    glassSliderPosition,
    prefersReducedResourceUsage,
    viewPixelRatio,
  );

  @override
  String toString() =>
      'GlassTraits(brightness: $brightness, interfaceLevel: $interfaceLevel, '
      'highContrast: $highContrast, boldText: $boldText, '
      'onOffSwitchLabels: $onOffSwitchLabels, reduceMotion: $reduceMotion, '
      'reduceTransparency: $reduceTransparency, '
      'prefersCrossFade: $prefersCrossFade, showBorders: $showBorders, '
      'reduceHighlighting: $reduceHighlighting, '
      'glassSliderPosition: $glassSliderPosition, '
      'prefersReducedResourceUsage: $prefersReducedResourceUsage, '
      'viewPixelRatio: $viewPixelRatio)';
}

/// The traits a [GlassTraitsOverride] sets for its subtree; a null field
/// keeps the enclosing value, or the platform's.
///
/// Flutter: `IconThemeData`, whose null fields keep the enclosing theme's.
///
/// See also:
///
///  * [GlassTraits], the traits it sets.
///  * [GlassTraitsOverride], which applies it.
@immutable
final class const GlassTraitsOverrideData({
  /// See [GlassTraits.brightness].
  final Brightness? brightness,

  /// See [GlassTraits.interfaceLevel].
  final GlassInterfaceLevel? interfaceLevel,

  /// See [GlassTraits.highContrast].
  final bool? highContrast,

  /// See [GlassTraits.boldText].
  final bool? boldText,

  /// See [GlassTraits.onOffSwitchLabels].
  final bool? onOffSwitchLabels,

  /// See [GlassTraits.reduceMotion].
  final bool? reduceMotion,

  /// See [GlassTraits.prefersCrossFade]; it applies under Reduce Motion.
  final bool? prefersCrossFade,

  /// See [GlassTraits.reduceTransparency].
  final bool? reduceTransparency,

  /// See [GlassTraits.showBorders].
  final bool? showBorders,

  /// See [GlassTraits.reduceHighlighting].
  final bool? reduceHighlighting,

  /// See [GlassTraits.glassSliderPosition].
  final double? glassSliderPosition,

  /// See [GlassTraits.prefersReducedResourceUsage].
  final bool? prefersReducedResourceUsage,
}) with Diagnosticable {
  /// Traits to set; the fields left null keep the enclosing values.
  this;

  /// A copy of these traits with the given fields set; the fields left null
  /// keep these traits' values.
  GlassTraitsOverrideData copyWith({
    Brightness? brightness,
    GlassInterfaceLevel? interfaceLevel,
    bool? highContrast,
    bool? boldText,
    bool? onOffSwitchLabels,
    bool? reduceMotion,
    bool? prefersCrossFade,
    bool? reduceTransparency,
    bool? showBorders,
    bool? reduceHighlighting,
    double? glassSliderPosition,
    bool? prefersReducedResourceUsage,
  }) => GlassTraitsOverrideData(
    brightness: brightness ?? this.brightness,
    interfaceLevel: interfaceLevel ?? this.interfaceLevel,
    highContrast: highContrast ?? this.highContrast,
    boldText: boldText ?? this.boldText,
    onOffSwitchLabels: onOffSwitchLabels ?? this.onOffSwitchLabels,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    prefersCrossFade: prefersCrossFade ?? this.prefersCrossFade,
    reduceTransparency: reduceTransparency ?? this.reduceTransparency,
    showBorders: showBorders ?? this.showBorders,
    reduceHighlighting: reduceHighlighting ?? this.reduceHighlighting,
    glassSliderPosition: glassSliderPosition ?? this.glassSliderPosition,
    prefersReducedResourceUsage:
        prefersReducedResourceUsage ?? this.prefersReducedResourceUsage,
  );

  /// These traits with the fields [other] sets wherever these leave one
  /// unset: this over [other], as `ButtonStyle.merge`.
  GlassTraitsOverrideData merge(GlassTraitsOverrideData? other) =>
      other?.copyWith(
        brightness: brightness,
        interfaceLevel: interfaceLevel,
        highContrast: highContrast,
        boldText: boldText,
        onOffSwitchLabels: onOffSwitchLabels,
        reduceMotion: reduceMotion,
        prefersCrossFade: prefersCrossFade,
        reduceTransparency: reduceTransparency,
        showBorders: showBorders,
        reduceHighlighting: reduceHighlighting,
        glassSliderPosition: glassSliderPosition,
        prefersReducedResourceUsage: prefersReducedResourceUsage,
      ) ??
      this;

  bool get _setsMedia =>
      brightness != null ||
      highContrast != null ||
      boldText != null ||
      onOffSwitchLabels != null;

  MediaQueryData _mediaAt(BuildContext context) {
    final media =
        MediaQuery.maybeOf(context) ??
        MediaQueryData.fromView(View.of(context));
    return media.copyWith(
      platformBrightness: brightness,
      highContrast: highContrast,
      boldText: boldText,
      onOffSwitchLabels: onOffSwitchLabels,
    );
  }

  bool get _setsColors =>
      brightness != null || highContrast != null || interfaceLevel != null;

  bool get _setsMotion => reduceMotion != null || prefersCrossFade != null;

  GlassPlatformSettings get _settings => GlassPlatformSettings(
    reduceTransparency: reduceTransparency,
    showBorders: showBorders,
    reduceHighlighting: reduceHighlighting,
    glassSliderPosition: glassSliderPosition,
    prefersReducedResourceUsage: prefersReducedResourceUsage,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassTraitsOverrideData &&
      other.brightness == brightness &&
      other.interfaceLevel == interfaceLevel &&
      other.highContrast == highContrast &&
      other.boldText == boldText &&
      other.onOffSwitchLabels == onOffSwitchLabels &&
      other.reduceMotion == reduceMotion &&
      other.prefersCrossFade == prefersCrossFade &&
      other.reduceTransparency == reduceTransparency &&
      other.showBorders == showBorders &&
      other.reduceHighlighting == reduceHighlighting &&
      other.glassSliderPosition == glassSliderPosition &&
      other.prefersReducedResourceUsage == prefersReducedResourceUsage;

  @override
  int get hashCode => Object.hash(
    brightness,
    interfaceLevel,
    highContrast,
    boldText,
    onOffSwitchLabels,
    reduceMotion,
    prefersCrossFade,
    reduceTransparency,
    showBorders,
    reduceHighlighting,
    glassSliderPosition,
    prefersReducedResourceUsage,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty('brightness', brightness, defaultValue: null))
      ..add(EnumProperty('interfaceLevel', interfaceLevel, defaultValue: null))
      ..add(
        DiagnosticsProperty('highContrast', highContrast, defaultValue: null),
      )
      ..add(DiagnosticsProperty('boldText', boldText, defaultValue: null))
      ..add(
        DiagnosticsProperty(
          'onOffSwitchLabels',
          onOffSwitchLabels,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty('reduceMotion', reduceMotion, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty(
          'prefersCrossFade',
          prefersCrossFade,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty(
          'reduceTransparency',
          reduceTransparency,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty('showBorders', showBorders, defaultValue: null))
      ..add(
        DiagnosticsProperty(
          'reduceHighlighting',
          reduceHighlighting,
          defaultValue: null,
        ),
      )
      ..add(
        DoubleProperty(
          'glassSliderPosition',
          glassSliderPosition,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty(
          'prefersReducedResourceUsage',
          prefersReducedResourceUsage,
          defaultValue: null,
        ),
      );
  }
}

/// Sets traits for the subtree below it ([data]); a null field keeps the
/// enclosing value, or the platform's.
///
/// UIKit: `traitOverrides`. Flutter keeps each trait where its readers read
/// it, and so does this door: brightness, contrast, Bold Text and On/Off
/// Labels go to `MediaQuery`, so Flutter's own widgets and an app's
/// `liquid_glass_renderer` glass follow them; Reduce Motion and Prefer
/// Cross-Fade go to `MotionTraitsOverride`; the Liquid Glass
/// slider, Reduce Transparency and the system's wish for less resource use
/// go to the renderer's `LiquidGlassTheme` too, below a `GlassScope`; the
/// interface level and the settings Flutter does not report stay here. A
/// subtree forced dark therefore also answers
/// `MediaQuery.platformBrightnessOf` with dark, as UIKit's
/// `userInterfaceStyle` does, and its default text takes the label
/// color of its traits. Around a page, it reaches the bars the page shares
/// with its navigator's others, while they show that page.
///
/// Three doors set traits, each over the same carriers: `MediaQuery`
/// (Flutter's, for its own fields), `MotionTraitsOverride` (for
/// motion), and this one, for all of them at once. The nearest door that
/// sets a trait wins.
///
/// A sheet, an alert or a popover shown from under it keeps every override
/// between it and its navigator, and follows the ones above the navigator
/// as they change; it takes its interface level from its own place.
///
/// See also:
///
///  * [GlassTraits], which reads them.
///  * `GlassEnvironmentOverride`, the same for the window.
class const GlassTraitsOverride({
  /// The traits to set.
  required final GlassTraitsOverrideData data,

  /// The subtree the traits apply to.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Sets the traits [data] gives for [child].
  this;

  @override
  State<GlassTraitsOverride> createState() => _GlassTraitsOverrideState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    data.debugFillProperties(properties);
  }
}

class _GlassTraitsOverrideState() extends State<GlassTraitsOverride> {
  // A field set or unset adds or takes away a carrier around the child,
  // which keeps its state by the key.
  final _child = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final child = KeyedSubtree(key: _child, child: widget.child);
    return _overriddenAt(
      context,
      this,
      data,
      data._setsColors ? GlassAmbientStyle(child: child) : child,
    );
  }
}

// [child] under every carrier [data] writes to, or under all of them where
// the child is to keep its place in the tree as [data] changes.
Widget _overriddenAt(
  BuildContext context,
  State owner,
  GlassTraitsOverrideData data,
  Widget child, {
  bool keepsPlace = false,
}) {
  final carrier = context.getInheritedWidgetOfExactType<GlassTraitsCarrier>();
  final carried = carrier?.carry(data, child, keepsPlace: keepsPlace) ?? child;
  return _traitsAt(
    context,
    owner,
    data,
    keepsPlace: keepsPlace,
    keepsPlace || data._setsMotion
        ? MotionTraitsOverride(
            reduceMotion: data.reduceMotion,
            prefersCrossFade: data.prefersCrossFade,
            child: carried,
          )
        : carried,
  );
}

/// [child] in [traits], the traits of another place: what a control draws
/// away from where its app put it, as a navigator's bar draws the items its
/// pages declare.
///
/// [child] keeps its place in the tree as [traits] change. It is set only
/// the traits that differ from those here, so a presentation shown from under
/// it keeps those and follows the rest as they change, and its default text
/// and icons keep the color around them while the traits that color label
/// text are the same here.
@internal
class const GlassTraitsPlace({
  /// The traits of the other place.
  required final GlassTraits traits,

  /// What is drawn here.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<GlassTraitsPlace> createState() => _GlassTraitsPlaceState();
}

class _GlassTraitsPlaceState() extends State<GlassTraitsPlace> {
  @override
  Widget build(BuildContext context) {
    final data = _apart(widget.traits, from: GlassTraits.of(context));
    return _overriddenAt(
      context,
      this,
      data,
      keepsPlace: true,
      GlassAmbientStyle(colored: data._setsColors, child: widget.child),
    );
  }
}

GlassTraitsOverrideData _apart(
  GlassTraits traits, {
  required GlassTraits from,
}) {
  T? apart<T>(T Function(GlassTraits) of) =>
      of(traits) == of(from) ? null : of(traits);
  // Prefer Cross-Fade reads off without Reduce Motion, so the two go together.
  final motion = apart((at) => (at.reduceMotion, at.prefersCrossFade));
  return GlassTraitsOverrideData(
    brightness: apart((at) => at.brightness),
    interfaceLevel: apart((at) => at.interfaceLevel),
    highContrast: apart((at) => at.highContrast),
    boldText: apart((at) => at.boldText),
    onOffSwitchLabels: apart((at) => at.onOffSwitchLabels),
    reduceMotion: motion?.$1,
    prefersCrossFade: motion?.$2,
    reduceTransparency: apart((at) => at.reduceTransparency),
    showBorders: apart((at) => at.showBorders),
    reduceHighlighting: apart((at) => at.reduceHighlighting),
    glassSliderPosition: apart((at) => at.glassSliderPosition),
    prefersReducedResourceUsage: apart((at) => at.prefersReducedResourceUsage),
  );
}

// The door again where a presentation shown from under it builds: only the
// carriers that do not carry themselves, MediaQuery and the door's scope;
// MotionTraitsOverride, LiquidGlassTheme and the ambient text and icon
// themes are captured on their own.
class const _CarriedTraits({
  required final GlassTraitsOverrideData data,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_CarriedTraits> createState() => _CarriedTraitsState();
}

class _CarriedTraitsState() extends State<_CarriedTraits> {
  final _child = GlobalKey();

  @override
  Widget build(BuildContext context) => _traitsAt(
    context,
    this,
    widget.data,
    KeyedSubtree(key: _child, child: widget.child),
  );
}

Widget _traitsAt(
  BuildContext context,
  State owner,
  GlassTraitsOverrideData data,
  Widget child, {
  bool keepsPlace = false,
}) {
  final outer = context.dependOnInheritedWidgetOfExactType<_GlassTraitsScope>();
  final scoped = _GlassTraitsScope(
    chain: InheritedThemeChain(owner: owner, value: data, outer: outer?.chain),
    interfaceLevel: data.interfaceLevel ?? outer?.interfaceLevel,
    settings: data._settings.merge(outer?.settings),
    child: child,
  );
  if (!keepsPlace && !data._setsMedia) return scoped;
  return MediaQuery(data: data._mediaAt(context), child: scoped);
}

class const _GlassTraitsScope({
  required final InheritedThemeChain<GlassTraitsOverrideData> chain,
  required final GlassInterfaceLevel? interfaceLevel,
  required final GlassPlatformSettings settings,
  required super.child,
}) extends InheritedTheme {
  @override
  Widget wrap(BuildContext context, Widget child) => chain.wrap(
    child,
    seen: context.getInheritedWidgetOfExactType<_GlassTraitsScope>()?.chain,
    builder: (data, child) => _CarriedTraits(data: data, child: child),
  );

  @override
  bool updateShouldNotify(_GlassTraitsScope oldWidget) =>
      interfaceLevel != oldWidget.interfaceLevel ||
      settings != oldWidget.settings ||
      chain != oldWidget.chain;
}

/// What a host adds to every [GlassTraitsOverride] below it: [carry] puts the
/// traits an override sets where the host's own readers read them, such as
/// a renderer's theme, which this library cannot name.
///
/// `GlassScope` places one for the liquid renderer's glass.
@internal
class const GlassTraitsCarrier({
  /// A child under the traits an override sets, written where the host
  /// reads them; with `keepsPlace` in the same widgets whatever it sets.
  required final Widget Function(
    GlassTraitsOverrideData data,
    Widget child, {
    bool keepsPlace,
  })
  carry,
  required super.child,
  super.key,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(GlassTraitsCarrier oldWidget) => false;
}
