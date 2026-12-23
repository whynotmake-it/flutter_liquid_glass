import 'dart:math' as math;
import 'dart:ui'
    show
        DisplayFeature,
        DisplayFeatureState,
        DisplayFeatureType,
        FlutterView,
        ViewPadding;

import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/foundation/environment.dart';
import 'package:apple_liquid_glass/src/foundation/keyboard.dart';
import 'package:apple_liquid_glass/src/foundation/platform_silent.dart'
    if (dart.library.ffi) 'package:apple_liquid_glass/src/foundation/platform_native.dart';
import 'package:apple_liquid_glass/src/foundation/traits.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Whether the iPhone Duo shows its side column: the vertical bar UIKit puts
/// along one edge of the screen, with the status bar in it.
///
/// One choice per app: a Flutter app is one view controller, and UIKit asks
/// it which it prefers.
enum GlassBarColumnBehavior() {
  /// The system decides; on the Duo the column shows.
  automatic,

  /// No column: the status bar goes back to the top, and the safe area with
  /// it.
  disabled,
}

final MotionHapticPlayer _haptics = createGlassHapticPlayer();

/// Reads what the operating system decides about the window and gives it to
/// [GlassEnvironment.of] below it, and the accessibility settings Flutter
/// does not report, which it gives to [GlassTraits.of].
///
/// On iOS it asks UIKit, synchronously, when it is first built and again on
/// every change of the window's metrics and every turn of the iPhone Duo's
/// hinge: the device class, the size classes, the side column, the regions
/// the hardware covers. While the Duo is half open it adds the crease to
/// [MediaQueryData.displayFeatures] as a fold, which Flutter does not report,
/// so dialogs and popups keep to one part of the screen. Elsewhere it reports
/// no window and [GlassEnvironment.of] derives the rest from the window.
/// Wherever UIKit gave none, the outermost scope derives the device class and
/// the size classes from the size of the [MediaQuery] above it, or of its
/// view where it stands above any, so on every platform a [MediaQuery] below
/// it that changes the size changes no class.
///
/// On iOS and macOS it reads the settings when it is first built and again
/// whenever the system posts a change: Reduce Transparency, Show Borders
/// (Button Shapes on iOS before 26.1), Reduce Highlighting Effects from
/// version 26.4, on macOS Reduce Motion and Increase
/// Contrast, which its embedder does not send, and on iOS Prefer Cross-Fade
/// Transitions, the Liquid Glass slider of iOS 27 and the system's
/// preference for reduced resource usage. On Windows it reads Reduce Motion
/// (Animation effects off) and Reduce Transparency (Transparency effects
/// off) when it is first built, and hears of no change: Flutter's engine
/// sends the accessibility features on `WM_THEMECHANGED` alone, and its
/// settings plugin reports only the brightness. It reads them all again
/// when Flutter reports a change of the accessibility features or of the
/// brightness, and when the app resumes, which on Windows is how a change
/// made in Settings arrives: coming back from Settings resumes the app. A
/// `GlassTraitsOverride` overrides them. In `flutter test` it reads nothing,
/// so a test does not depend on the settings of the machine it runs on.
///
/// On every platform the outermost scope reports the motion preferences
/// through a [MotionPlatformTraits], so motions follow Reduce Motion while
/// they run. A reported Reduce Motion or Increase Contrast adds to what
/// Flutter reports and never turns it off: the contrast goes into
/// [MediaQueryData.highContrast] below the scope.
///
/// On iOS the outermost scope also reads UIKit's keyboard notifications for
/// [GlassKeyboard.of], and puts a keyboard that a finger drags down
/// ([GlassKeyboardDismissRegion]) into the bottom view inset below it frame
/// by frame, which Flutter's engine leaves at the open height until the
/// finger lets go ([GlassKeyboard.heightOf]). `GlassScope.keyboardReader`
/// reads a keyboard of an app's or a test's in their place.
///
/// The outermost scope also plays the controls' haptics through the
/// platform: UIKit's feedback generators on iOS, readied as a finger lands,
/// with soft and rigid impacts in their own styles and impacts at an
/// intensity; the Force Touch trackpad on macOS, under a finger on it.
///
/// `GlassScope` puts one at the root. The outermost one reads the platform;
/// any below it hand it the side column `GlassScope.barColumnBehavior` asks
/// for and lay its fold and contrast into the [MediaQuery] they find, so an
/// app can put one above its `WidgetsApp` or below `GlassScope` alike.
///
/// See also:
///
///  * [GlassEnvironment], which reads its report of the window.
///  * [GlassTraits], which reads its accessibility settings.
///  * [GlassKeyboard], the keyboard it reports.
class GlassPlatformScope extends StatefulWidget {
  /// Reads the platform for [child].
  const GlassPlatformScope({required this.child, super.key})
    : _barColumnBehavior = null,
      _keyboardReader = null,
      _platformReader = null;

  const GlassPlatformScope._configured({
    required this.child,
    required this._barColumnBehavior,
    required this._keyboardReader,
    required this._platformReader,
  });

  /// The subtree.
  final Widget child;

  final GlassBarColumnBehavior? _barColumnBehavior;
  final GlassKeyboardReader? _keyboardReader;
  final GlassPlatformReader? _platformReader;

  @override
  State<GlassPlatformScope> createState() => _GlassPlatformScopeState();
}

/// Package-internal members of [GlassPlatformScope].
@internal
extension GlassPlatformScopeInternal on GlassPlatformScope {
  /// The platform scope of a `GlassScope`: it reads the platform for
  /// [child], or hands the scope above it [barColumnBehavior]
  /// (`GlassScope.barColumnBehavior`).
  ///
  /// [keyboardReader] (`GlassScope.keyboardReader`) reads the keyboard in
  /// place of the platform's, and [platformReader], this package's tests'
  /// stand-in for the platform, every part; the outermost scope alone reads
  /// either.
  static Widget configured({
    required Widget child,
    GlassBarColumnBehavior? barColumnBehavior,
    GlassKeyboardReader? keyboardReader,
    GlassPlatformReader? platformReader,
  }) => GlassPlatformScope._configured(
    barColumnBehavior: barColumnBehavior,
    keyboardReader: keyboardReader,
    platformReader: platformReader,
    child: child,
  );

  /// The report of the nearest scope with the device class and the size
  /// classes the outermost scope derived from the window where the platform
  /// reported none, as [GlassEnvironment.of] reads them; null with no scope.
  static GlassPlatformReport? windowOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_GlassPlatformInherited>()
      ?.window;
}

class _GlassPlatformScopeState()
    extends State<GlassPlatformScope>
    with WidgetsBindingObserver {
  GlassPlatformReader? _reader;
  _GlassPlatformScopeState? _reading;
  final _below = <_GlassPlatformScopeState>[];
  bool _applying = false;
  bool _started = false;
  GlassPlatformReport _report = GlassPlatformReport.none;
  GlassPlatformSettings _settings = GlassPlatformSettings.none;
  GlassKeyboard? _keyboard;
  GlassKeyboardTracking? _keyboardTracking;
  ({List<DisplayFeature> ambient, Rect fold, List<DisplayFeature> features})?
  _withFold;
  bool _sizedByView = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final above = context
        .getInheritedWidgetOfExactType<_GlassPlatformInherited>()
        ?.scope;
    if (above != null) {
      assert(
        widget._keyboardReader == null && widget._platformReader == null,
        'The outermost GlassScope alone reads the keyboard: a GlassScope '
        'below another was given a keyboardReader.',
      );
      _reading = above.._below.add(this);
      return;
    }
    final platform = widget._platformReader ?? createGlassPlatformReader();
    final reader = switch (widget._keyboardReader) {
      null => platform,
      final keyboard => GlassPlatformReader(
        settings: platform.settings,
        window: platform.window,
        keyboard: keyboard,
      ),
    };
    _reader = reader;
    _report = reader.window?.read() ?? GlassPlatformReport.none;
    _settings = reader.settings?.read() ?? GlassPlatformSettings.none;
    _keyboard = reader.keyboard?.read();
    reader.window?.addListener(_readWindow);
    reader.settings?.addListener(_readSettings);
    reader.keyboard?.addListener(_readKeyboard);
    WidgetsBinding.instance.addObserver(this);
    _applyBarColumnBehavior();
    final keyboard = reader.keyboard;
    final view = View.maybeOf(context);
    _view = view;
    if (view != null) _metricsRead(view);
    if (keyboard == null || view == null) return;
    _keyboardTracking =
        GlassKeyboardTracking(
            clock: MotionClockScope.of(context),
            read: keyboard.readFrame,
            rest: () => _keyboard,
            inset: () => view.viewInsets.bottom / view.devicePixelRatio,
            arm: keyboard.setDismissPoints,
            start: () => _startKeyboardTracking(keyboard),
          )
          ..height.addListener(_keyboardDragged)
          ..interactive.addListener(_keyboardDragged);
  }

  bool _startKeyboardTracking(GlassKeyboardReader keyboard) {
    final tracks = keyboard.track(_keyboardMoved);
    if (!tracks) {
      // After the frame: a region asks while it is laid, inside a build, and
      // the answer changes how a later drag goes, not what this frame shows.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    return tracks;
  }

  void _keyboardDragged() => setState(() {});

  void _keyboardMoved() {
    if (!mounted) return;
    _keyboardTracking?.moved();
  }

  @override
  void didUpdateWidget(GlassPlatformScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(
      identical(oldWidget._keyboardReader, widget._keyboardReader) &&
          identical(oldWidget._platformReader, widget._platformReader),
      "A GlassScope reads its keyboardReader once: give it the same reader "
      'in every build.',
    );
    if (oldWidget._barColumnBehavior != widget._barColumnBehavior) {
      (_reading ?? this)._applyBarColumnBehavior();
    }
  }

  GlassBarColumnBehavior get _barColumnBehavior {
    for (final scope in _below.reversed) {
      if (scope.widget._barColumnBehavior case final behavior?) return behavior;
    }
    return widget._barColumnBehavior ?? GlassBarColumnBehavior.disabled;
  }

  void _applyBarColumnBehavior() {
    final window = _reader?.window;
    if (window == null || _applying) return;
    _applying = true;
    // After the frame: UIKit changes the safe area inside the call and
    // Flutter reports it before the call returns, which no build can take.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _applying = false;
      if (!mounted) return;
      window.setBarColumnBehavior(_barColumnBehavior);
    });
  }

  // The view's metrics the window was last read at. A keyboard's move
  // changes only its insets and the padding Flutter derives from them, so
  // every frame of one reads no part of the platform.
  FlutterView? _view;
  Size _size = Size.zero;
  double _pixelRatio = 0;
  ViewPadding _viewPadding = ViewPadding.zero;
  List<DisplayFeature> _displayFeatures = const [];

  void _metricsRead(FlutterView view) {
    _size = view.physicalSize;
    _pixelRatio = view.devicePixelRatio;
    _viewPadding = view.viewPadding;
    _displayFeatures = view.displayFeatures;
  }

  bool _metricsMoved(FlutterView view) =>
      view.physicalSize != _size ||
      view.devicePixelRatio != _pixelRatio ||
      !_samePadding(view.viewPadding, _viewPadding) ||
      !listEquals(view.displayFeatures, _displayFeatures);

  static bool _samePadding(ViewPadding a, ViewPadding b) =>
      a.left == b.left &&
      a.top == b.top &&
      a.right == b.right &&
      a.bottom == b.bottom;

  @override
  void didChangeMetrics() {
    final view = _view;
    if (view == null || _metricsMoved(view)) {
      if (view != null) _metricsRead(view);
      _readWindow();
      if (_sizedByView) setState(() {});
    }
    _keyboardTracking?.moved();
  }

  @override
  void didChangeAccessibilityFeatures() => _readSettings();

  @override
  void didChangePlatformBrightness() => _readSettings();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _readSettings();
    _readWindow();
  }

  void _readWindow() {
    final report = _reader!.window?.read() ?? GlassPlatformReport.none;
    if (report == _report) return;
    if (report.barColumn != _report.barColumn) _applyBarColumnBehavior();
    setState(() => _report = report);
  }

  void _readSettings() {
    final settings = _reader!.settings?.read() ?? GlassPlatformSettings.none;
    if (settings == _settings) return;
    setState(() => _settings = settings);
  }

  void _readKeyboard() {
    final keyboard = _reader!.keyboard?.read();
    if (keyboard == _keyboard) return;
    setState(() => _keyboard = keyboard);
  }

  @override
  void dispose() {
    final reading = _reading;
    if (reading != null && reading._below.remove(this)) {
      reading._applyBarColumnBehavior();
    }
    final reader = _reader;
    if (reader != null) {
      reader.window?.removeListener(_readWindow);
      reader.settings?.removeListener(_readSettings);
      reader.keyboard?.removeListener(_readKeyboard);
      WidgetsBinding.instance.removeObserver(this);
    }
    _keyboardTracking
      ?..height.removeListener(_keyboardDragged)
      ..interactive.removeListener(_keyboardDragged)
      ..dispose();
    super.dispose();
  }

  // MediaQuery tells its dependents about display features by the list's
  // identity, so the list is made again only when the fold or the ambient
  // features change.
  List<DisplayFeature> _featuresWith(List<DisplayFeature> ambient, Rect fold) {
    final kept = _withFold;
    if (kept != null && identical(kept.ambient, ambient) && kept.fold == fold) {
      return kept.features;
    }
    final features = List<DisplayFeature>.unmodifiable([
      ...ambient,
      DisplayFeature(
        bounds: fold,
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ]);
    _withFold = (ambient: ambient, fold: fold, features: features);
    return features;
  }

  GlassPlatformReport _windowOf(
    GlassPlatformReport report,
    MediaQueryData? media,
  ) {
    final view = _view;
    _sizedByView = media == null;
    final size =
        media?.size ??
        (view == null || view.devicePixelRatio <= 0
            ? null
            : view.physicalSize / view.devicePixelRatio);
    if (size == null) return report;
    final (formFactor, horizontal, vertical) = glassWindowClasses(
      report,
      size,
      view?.display,
    );
    return GlassPlatformReport(
      formFactor: formFactor,
      horizontalSizeClass: horizontal,
      verticalSizeClass: vertical,
      barColumn: report.barColumn,
      windowControls: report.windowControls,
      occlusions: report.occlusions,
      fold: report.fold,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      FlagProperty(
        'keyboard tracked',
        value: (_reading ?? this)._keyboardTracking?.tracks ?? false,
        ifTrue: 'keyboard tracked',
        ifFalse: 'keyboard follows the view insets',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    final Widget child;
    final GlassPlatformReport report;
    final GlassPlatformSettings settings;
    if (_reader != null) {
      report = _report;
      settings = _settings;
      child = MotionHapticScope(
        defaultPlayer: _haptics,
        child: _GlassPlatformInherited(
          scope: this,
          report: report,
          window: _windowOf(report, media),
          child: _GlassPlatformSettingsInherited(
            settings: settings,
            child: MotionPlatformTraits(
              reduceMotion: settings.reduceMotion ?? false,
              prefersCrossFade: settings.prefersCrossFade,
              child: GlassKeyboardScope(
                keyboard: _keyboardTracking?.interactive.value ?? false
                    ? _keyboard?.inPhase(GlassKeyboardPhase.interactive)
                    : _keyboard,
                tracking: _keyboardTracking,
                dragged: _keyboardTracking?.height.value != null,
                child: widget.child,
              ),
            ),
          ),
        ),
      );
    } else {
      report = GlassPlatformReport.maybeOf(context)!;
      settings = GlassPlatformSettings.maybeOf(context)!;
      child = widget.child;
    }
    if (media == null) return child;
    final fold = report.fold;
    final ambient = media.displayFeatures;
    final folded =
        fold == null ||
            ambient.any(
              (feature) =>
                  feature.type == DisplayFeatureType.fold ||
                  feature.type == DisplayFeatureType.hinge,
            )
        ? media
        : media.copyWith(displayFeatures: _featuresWith(ambient, fold));
    final contrasted = (settings.highContrast ?? false) && !folded.highContrast
        ? folded.copyWith(highContrast: true)
        : folded;
    // Flutter's padding is the view padding less the insets, so it follows
    // the dragged keyboard too.
    final dragged = _keyboardTracking?.height.value;
    return MediaQuery(
      data: dragged == null
          ? contrasted
          : contrasted.copyWith(
              viewInsets: contrasted.viewInsets.copyWith(bottom: dragged),
              padding: contrasted.padding.copyWith(
                bottom: math.max(
                  contrasted.padding.bottom,
                  contrasted.viewPadding.bottom - dragged,
                ),
              ),
            ),
      child: child,
    );
  }
}

class const _GlassPlatformInherited({
  required final _GlassPlatformScopeState scope,
  required final GlassPlatformReport report,
  required final GlassPlatformReport window,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_GlassPlatformInherited oldWidget) =>
      report != oldWidget.report || window != oldWidget.window;
}

/// What the operating system reported about the window; null where it said
/// nothing.
@immutable
final class const GlassPlatformReport({
  /// The device class.
  final GlassFormFactor? formFactor,

  /// The horizontal size class.
  final GlassSizeClass? horizontalSizeClass,

  /// The vertical size class.
  final GlassSizeClass? verticalSizeClass,

  /// The side column.
  final GlassBarColumn? barColumn,

  /// The window buttons.
  final GlassWindowControls? windowControls,

  /// The regions the hardware covers, in the view's coordinates.
  final List<Rect>? occlusions,

  /// The crease's band while the iPhone Duo is half open.
  final Rect? fold,
}) {
  /// A report of the given values.
  this;

  /// The report of a window UIKit describes, in the view's points.
  ///
  /// [windowRegions] are an iPad window's occlusion regions: the window
  /// buttons, a region in a top corner, and the status bar's band along a
  /// whole edge, which is no button. The buttons' line is the first row's,
  /// [GlassWindowControls.rowCenter] below the safe area's top, and never
  /// the region's own, which lags the window while a hand drags it.
  ///
  /// [activeDivisions] are UIKit's active division regions, the crease's band
  /// among them. The band is the fold unless the hinge is known to be closed
  /// or fully open, or it does not lie inside the view: for a moment after
  /// the Duo closes, the cover display still reports the inner display's
  /// band, turned and active. The hinge's first report comes after the first
  /// frame, so an unknown hinge decides nothing.
  factory GlassPlatformReport.fromUIKit({
    required GlassFormFactor? formFactor,
    required GlassSizeClass? horizontalSizeClass,
    required GlassSizeClass? verticalSizeClass,
    required GlassBarColumnSide? barColumnSide,
    required Size size,
    required EdgeInsets safeArea,
    required List<Rect> occlusions,
    required List<Rect> activeDivisions,
    required bool hingeFlat,
    List<Rect> windowRegions = const [],
  }) {
    final window = (Offset.zero & size).inflate(_edgeTolerance);
    Rect? fold;
    if (!hingeFlat) {
      for (final band in activeDivisions) {
        if (window.contains(band.topLeft) &&
            window.contains(band.bottomRight)) {
          fold = band;
          break;
        }
      }
    }
    double? left;
    double? right;
    for (final region in windowRegions) {
      if (region.width >= size.width - _edgeTolerance ||
          region.height >= size.height - _edgeTolerance) {
        continue;
      }
      if (region.center.dx < size.width / 2) {
        left = math.max(left ?? 0, region.right);
      } else {
        right = math.max(right ?? 0, size.width - region.left);
      }
    }
    return GlassPlatformReport(
      formFactor: formFactor,
      horizontalSizeClass: horizontalSizeClass,
      verticalSizeClass: verticalSizeClass,
      windowControls: left == null && right == null
          ? GlassWindowControls.none
          : GlassWindowControls(
              left: left,
              right: right,
              lineCenter: safeArea.top + GlassWindowControls.rowCenter,
            ),
      barColumn: switch (barColumnSide) {
        null => GlassBarColumn.none,
        GlassBarColumnSide.left => GlassBarColumn(
          side: GlassBarColumnSide.left,
          reservedWidth: safeArea.left,
        ),
        GlassBarColumnSide.right => GlassBarColumn(
          side: GlassBarColumnSide.right,
          reservedWidth: safeArea.right,
        ),
      },
      occlusions: List.unmodifiable(occlusions),
      fold: fold,
    );
  }

  /// Nothing reported.
  static const none = GlassPlatformReport();

  static const _edgeTolerance = 0.5;

  /// The report of the nearest [GlassPlatformScope], if any.
  static GlassPlatformReport? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_GlassPlatformInherited>()
      ?.report;

  @override
  bool operator ==(Object other) =>
      other is GlassPlatformReport &&
      other.formFactor == formFactor &&
      other.horizontalSizeClass == horizontalSizeClass &&
      other.verticalSizeClass == verticalSizeClass &&
      other.barColumn == barColumn &&
      other.windowControls == windowControls &&
      listEquals(other.occlusions, occlusions) &&
      other.fold == fold;

  @override
  int get hashCode => Object.hash(
    formFactor,
    horizontalSizeClass,
    verticalSizeClass,
    barColumn,
    windowControls,
    occlusions == null ? null : Object.hashAll(occlusions!),
    fold,
  );

  @override
  String toString() =>
      'GlassPlatformReport(formFactor: $formFactor, '
      'horizontalSizeClass: $horizontalSizeClass, '
      'verticalSizeClass: $verticalSizeClass, barColumn: $barColumn, '
      'windowControls: $windowControls, occlusions: $occlusions, '
      'fold: $fold)';
}

class const _GlassPlatformSettingsInherited({
  required final GlassPlatformSettings settings,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_GlassPlatformSettingsInherited oldWidget) =>
      settings != oldWidget.settings;
}

/// The accessibility settings the operating system reported that Flutter
/// does not; null where it said nothing.
@immutable
final class const GlassPlatformSettings({
  /// See [GlassTraits.reduceMotion].
  final bool? reduceMotion,

  /// See [GlassTraits.highContrast].
  final bool? highContrast,

  /// See [GlassTraits.reduceTransparency].
  final bool? reduceTransparency,

  /// See [GlassTraits.showBorders].
  final bool? showBorders,

  /// See [GlassTraits.prefersCrossFade].
  final bool? prefersCrossFade,

  /// See [GlassTraits.reduceHighlighting].
  final bool? reduceHighlighting,

  /// See [GlassTraits.glassSliderPosition].
  final double? glassSliderPosition,

  /// See [GlassTraits.prefersReducedResourceUsage].
  final bool? prefersReducedResourceUsage,
}) {
  /// Settings of the given values.
  this;

  /// Nothing reported.
  static const none = GlassPlatformSettings();

  /// These settings over [other]: what these leave null comes from
  /// [other], in `ButtonStyle.merge`'s direction.
  GlassPlatformSettings merge(GlassPlatformSettings? other) {
    if (other == null) return this;
    return GlassPlatformSettings(
      reduceMotion: reduceMotion ?? other.reduceMotion,
      highContrast: highContrast ?? other.highContrast,
      reduceTransparency: reduceTransparency ?? other.reduceTransparency,
      showBorders: showBorders ?? other.showBorders,
      prefersCrossFade: prefersCrossFade ?? other.prefersCrossFade,
      reduceHighlighting: reduceHighlighting ?? other.reduceHighlighting,
      glassSliderPosition: glassSliderPosition ?? other.glassSliderPosition,
      prefersReducedResourceUsage:
          prefersReducedResourceUsage ?? other.prefersReducedResourceUsage,
    );
  }

  /// The settings the nearest reading [GlassPlatformScope] reported, if any.
  static GlassPlatformSettings? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_GlassPlatformSettingsInherited>()
      ?.settings;

  @override
  bool operator ==(Object other) =>
      other is GlassPlatformSettings &&
      other.reduceMotion == reduceMotion &&
      other.highContrast == highContrast &&
      other.reduceTransparency == reduceTransparency &&
      other.showBorders == showBorders &&
      other.prefersCrossFade == prefersCrossFade &&
      other.reduceHighlighting == reduceHighlighting &&
      other.glassSliderPosition == glassSliderPosition &&
      other.prefersReducedResourceUsage == prefersReducedResourceUsage;

  @override
  int get hashCode => Object.hash(
    reduceMotion,
    highContrast,
    reduceTransparency,
    showBorders,
    prefersCrossFade,
    reduceHighlighting,
    glassSliderPosition,
    prefersReducedResourceUsage,
  );

  @override
  String toString() =>
      'GlassPlatformSettings(reduceMotion: $reduceMotion, '
      'highContrast: $highContrast, reduceTransparency: $reduceTransparency, '
      'showBorders: $showBorders, prefersCrossFade: $prefersCrossFade, '
      'reduceHighlighting: $reduceHighlighting, '
      'glassSliderPosition: $glassSliderPosition, '
      'prefersReducedResourceUsage: $prefersReducedResourceUsage)';
}

/// Reads the platform for a [GlassPlatformScope]: each part where the
/// platform has it, null where it has nothing to read.
@immutable
final class const GlassPlatformReader({
  /// The accessibility settings Flutter does not report.
  final GlassSettingsReader? settings,

  /// What the operating system decides about the window.
  final GlassWindowReader? window,

  /// The software keyboard.
  final GlassKeyboardReader? keyboard,
}) {
  /// A reader of the given parts.
  this;

  /// Reads nothing, for platforms that have nothing to read.
  static const none = GlassPlatformReader();
}

/// Reads the accessibility settings a platform reports that Flutter does
/// not, and notifies when one may have changed.
abstract interface class GlassSettingsReader() implements Listenable {
  /// The settings now.
  GlassPlatformSettings read();
}

/// Reads what the operating system decides about the window.
///
/// It notifies when something changed that no change of the window's metrics
/// reports: the hinge.
abstract interface class GlassWindowReader() implements Listenable {
  /// What the platform reports about the window now.
  GlassPlatformReport read();

  /// Asks the platform to show or hide the iPhone Duo's side column.
  void setBarColumnBehavior(GlassBarColumnBehavior behavior);
}

/// Reads the software keyboard, and notifies on each of the platform's
/// keyboard notifications.
abstract interface class GlassKeyboardReader() implements Listenable {
  /// The keyboard as the platform last reported it, or null before it
  /// reported any.
  GlassKeyboard? read();

  /// Starts reading the keyboard's frame in each display frame, calling
  /// [moved] whenever it starts to move or a finger starts or stops dragging
  /// it; false where the platform cannot, and the view insets tell the
  /// keyboard's height.
  ///
  /// The scope calls it once, when the first [GlassKeyboardDismissRegion]
  /// is laid below it, not when it starts: a finger drags the keyboard only
  /// from a region, and on iOS it adds an input accessory view to Flutter's
  /// text input view. [read] starts with the scope.
  bool track(VoidCallback moved);

  /// The keyboard's latest frame, once [track] answered true.
  GlassKeyboardReading readFrame();

  /// Tells the platform where the touches now down landed that may drag the
  /// keyboard down, in the view's logical pixels.
  void setDismissPoints(List<Offset> points);
}
