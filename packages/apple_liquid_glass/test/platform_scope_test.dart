import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/liquid.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// What UIKit reported on the iPhone Duo simulator, iOS 27.2: the inner
// display half open (the kit's row, its crease's band) and the status
// cluster of the side column.
const _duo = GlassTestWindows.duoInnerHalfOpen;
final _band = _duo.displayFeatures.single.bounds;
const _statusCluster = Rect.fromLTWH(867, 0, 84, 124);

// An iPad window under the status bar.
const _window = Size(667, 700);

GlassPlatformReport _innerReport({
  List<Rect> activeDivisions = const [],
  bool hingeFlat = false,
  GlassBarColumnSide? barColumnSide = GlassBarColumnSide.right,
  Size? size,
}) => GlassPlatformReport.fromUIKit(
  formFactor: GlassFormFactor.phone,
  horizontalSizeClass: GlassSizeClass.regular,
  verticalSizeClass: GlassSizeClass.regular,
  barColumnSide: barColumnSide,
  size: size ?? _duo.size,
  safeArea: _duo.padding,
  occlusions: const [_statusCluster],
  activeDivisions: activeDivisions,
  hingeFlat: hingeFlat,
);

final class _FakeWindow(var GlassPlatformReport report)
    extends ChangeNotifier
    implements GlassWindowReader {
  int reads = 0;
  final behaviors = <GlassBarColumnBehavior>[];

  bool get listened => hasListeners;

  @override
  GlassPlatformReport read() {
    reads++;
    return report;
  }

  @override
  void setBarColumnBehavior(GlassBarColumnBehavior behavior) =>
      behaviors.add(behavior);

  void change(GlassPlatformReport next) {
    report = next;
    notifyListeners();
  }
}

final class _FakeSettings()
    extends ChangeNotifier
    implements GlassSettingsReader {
  GlassPlatformSettings value = GlassPlatformSettings.none;
  int reads = 0;

  bool get listened => hasListeners;

  @override
  GlassPlatformSettings read() {
    reads++;
    return value;
  }

  void change(GlassPlatformSettings next) {
    value = next;
    notifyListeners();
  }
}

final class _FakeKeyboard()
    extends ChangeNotifier
    implements GlassKeyboardReader {
  GlassKeyboard? value;
  int reads = 0;

  bool get listened => hasListeners;

  @override
  GlassKeyboard? read() {
    reads++;
    return value;
  }

  @override
  bool track(VoidCallback moved) => false;

  @override
  GlassKeyboardReading readFrame() => throw StateError('never tracked');

  @override
  void setDismissPoints(List<Offset> points) {}

  void move(GlassKeyboard next) {
    value = next;
    notifyListeners();
  }
}

final class _FakeReader(GlassPlatformReport report) {
  this : window = _FakeWindow(report);

  final _FakeWindow window;
  final settings = _FakeSettings();
  final keyboard = _FakeKeyboard();
  late final platform = GlassPlatformReader(
    settings: settings,
    window: window,
    keyboard: keyboard,
  );

  bool get listened =>
      window.listened || settings.listened || keyboard.listened;
}

final class _Probe() {
  GlassEnvironment? environment;
  GlassPlatformReport? report;
  int builds = 0;

  Widget widget() => Builder(
    builder: (context) {
      builds++;
      environment = GlassEnvironment.of(context);
      report = GlassPlatformReport.maybeOf(context);
      return const SizedBox();
    },
  );
}

final class _Traits() {
  GlassTraits? seen;
  int builds = 0;

  Widget widget() => Builder(
    builder: (context) {
      builds++;
      seen = GlassTraits.of(context);
      return const SizedBox();
    },
  );
}

const _allOn = GlassPlatformSettings(
  reduceTransparency: true,
  showBorders: true,
  prefersCrossFade: true,
  glassSliderPosition: 0.4,
  prefersReducedResourceUsage: true,
);

final class _Features() {
  List<DisplayFeature>? seen;

  Widget widget() => Builder(
    builder: (context) {
      seen = MediaQuery.of(context).displayFeatures;
      return const SizedBox();
    },
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  GlassBarColumnBehavior? behavior,
  _FakeReader? reader,
}) => tester.pumpWidget(
  MediaQuery.fromView(
    view: tester.view,
    child: GlassPlatformScopeInternal.configured(
      barColumnBehavior: behavior,
      platformReader: reader?.platform,
      child: child,
    ),
  ),
);

void main() {
  group('a report of what UIKit says', () {
    test(
      'folds on the active band while the hinge is half open or unknown',
      () {
        expect(_innerReport(activeDivisions: [_band]).fold, _band);
        expect(_innerReport().fold, isNull);
      },
    );

    test('a closed or fully open hinge folds nothing', () {
      expect(
        _innerReport(activeDivisions: [_band], hingeFlat: true).fold,
        isNull,
      );
    });

    test('a band that does not lie in the view folds nothing', () {
      // The cover display, a moment after closing: the inner display's band,
      // turned and still active.
      expect(
        _innerReport(
          activeDivisions: [
            Rect.fromLTWH(_band.top, _band.left, _band.height, _band.width),
          ],
          size: GlassTestWindows.duoCover.size,
        ).fold,
        isNull,
      );
    });

    test('the column takes the safe area of its side', () {
      expect(
        _innerReport().barColumn,
        GlassBarColumn(
          side: GlassBarColumnSide.right,
          reservedWidth: _duo.padding.right,
        ),
      );
      expect(
        _innerReport(barColumnSide: GlassBarColumnSide.left).barColumn,
        GlassBarColumn(
          side: GlassBarColumnSide.left,
          reservedWidth: _duo.padding.left,
        ),
      );
      expect(
        _innerReport(barColumnSide: null).barColumn,
        GlassBarColumn.none,
      );
    });

    test("an iPad window's buttons come from its small occlusion region, on "
        "the first row's line, and the status bar's band is none of "
        'them', () {
      GlassPlatformReport window(List<Rect> regions, {Size size = _window}) =>
          GlassPlatformReport.fromUIKit(
            formFactor: GlassFormFactor.tablet,
            horizontalSizeClass: GlassSizeClass.compact,
            verticalSizeClass: GlassSizeClass.regular,
            barColumnSide: null,
            size: size,
            safeArea: const EdgeInsets.only(top: 32, bottom: 10),
            occlusions: const [],
            activeDivisions: const [],
            hingeFlat: true,
            windowRegions: regions,
          );
      expect(
        window(const [
          Rect.fromLTWH(0, 0, 667, 32),
          Rect.fromLTWH(21, 43, 41, 22),
        ]).windowControls,
        const GlassWindowControls(left: 62, lineCenter: 54),
      );
      expect(
        window(const [
          Rect.fromLTWH(0, 0, 32, 834),
        ], size: const Size(1210, 834)).windowControls,
        GlassWindowControls.none,
      );
      expect(_innerReport().windowControls, GlassWindowControls.none);
    });
  });

  group('GlassPlatformScope', () {
    testWidgets('gives the first frame what the platform reports', (
      tester,
    ) async {
      GlassTestWindows.iPhoneLandscape.apply(tester);
      final reader = _FakeReader(_innerReport());
      final probe = _Probe();
      await _pump(tester, probe.widget(), reader: reader);

      expect(
        probe.environment,
        GlassEnvironment(
          horizontalSizeClass: GlassSizeClass.regular,
          barColumn: GlassBarColumn(
            side: GlassBarColumnSide.right,
            reservedWidth: _duo.padding.right,
          ),
          occlusions: const [_statusCluster],
        ),
      );
    });

    testWidgets("an app's haptic player plays over the platform's, above "
        'the scope and below it', (tester) async {
      late BuildContext leaf;
      final probe = Builder(
        builder: (context) {
          leaf = context;
          return const SizedBox.shrink();
        },
      );
      for (final above in [true, false]) {
        final app = MotionHapticRecorder();
        Widget reading(Widget child) => MediaQuery.fromView(
          view: tester.view,
          child: GlassPlatformScopeInternal.configured(child: child),
        );
        await tester.pumpWidget(
          above
              ? MotionHapticScope(player: app, child: reading(probe))
              : reading(MotionHapticScope(player: app, child: probe)),
        );
        MotionHaptic.rigidImpact.play(leaf);
        expect(app.played, [MotionHaptic.rigidImpact], reason: 'above: $above');
      }
    });

    testWidgets("an app's override wins, above the scope too", (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport());
      final probe = _Probe();
      await tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: GlassEnvironmentOverride(
            formFactor: GlassFormFactor.tablet,
            barColumn: GlassBarColumn.none,
            child: GlassPlatformScopeInternal.configured(
              platformReader: reader.platform,
              child: probe.widget(),
            ),
          ),
        ),
      );

      expect(probe.environment!.formFactor, GlassFormFactor.tablet);
      expect(probe.environment!.barColumn, GlassBarColumn.none);
      expect(
        probe.environment!.horizontalSizeClass,
        GlassSizeClass.regular,
      );
    });

    testWidgets("reads the window again when the view's size, padding, "
        'pixel ratio or display features change, and its report reaches the '
        'environment; the settings and the keyboard are not read', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      final reader = _FakeReader(_innerReport());
      final probe = _Probe();
      await _pump(tester, probe.widget(), reader: reader);
      final settings = reader.settings.reads;
      final keyboard = reader.keyboard.reads;

      for (final (change, what) in <(void Function(), String)>[
        (() => tester.view.physicalSize = const Size(900, 700), 'size'),
        (
          () => tester.view.padding = const FakeViewPadding(top: 40),
          'padding',
        ),
        (
          () => tester.view.viewPadding = const FakeViewPadding(top: 40),
          'view padding',
        ),
        (() => tester.view.devicePixelRatio = 2, 'pixel ratio'),
        (
          () => tester.view.displayFeatures = const [
            DisplayFeature(
              bounds: Rect.fromLTWH(440, 0, 20, 700),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureFlat,
            ),
          ],
          'display features',
        ),
      ]) {
        final reads = reader.window.reads;
        change();
        await tester.pump();
        expect(
          reader.window.reads,
          what == 'padding' ? reads : reads + 1,
          reason: what,
        );
      }
      expect(reader.settings.reads, settings);
      expect(reader.keyboard.reads, keyboard);

      reader.window.report = _innerReport(
        barColumnSide: GlassBarColumnSide.left,
      );
      tester.view.physicalSize = const Size(901, 700);
      await tester.pump();
      expect(probe.environment!.barColumn.side, GlassBarColumnSide.left);
    });

    testWidgets('ten frames of the keyboard moving the view insets read no '
        'part of the platform', (tester) async {
      addTearDown(tester.view.reset);
      final reader = _FakeReader(_innerReport());
      await _pump(tester, const SizedBox(), reader: reader);
      final window = reader.window.reads;
      final settings = reader.settings.reads;
      final keyboard = reader.keyboard.reads;
      for (var i = 1; i <= 10; i++) {
        tester.view.viewInsets = FakeViewPadding(bottom: i * 90.0);
        await tester.pump(glassPumpStep);
      }
      expect(reader.window.reads, window);
      expect(reader.settings.reads, settings);
      expect(reader.keyboard.reads, keyboard);
    });

    testWidgets("each part is read on its own triggers: an accessibility "
        "change reads the settings, a keyboard's notice the keyboard, the "
        "hinge's notice the window, each once and nothing else", (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport());
      await _pump(tester, const SizedBox(), reader: reader);
      ({int window, int settings, int keyboard}) reads() => (
        window: reader.window.reads,
        settings: reader.settings.reads,
        keyboard: reader.keyboard.reads,
      );

      var before = reads();
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(reads(), (
        window: before.window,
        settings: before.settings + 1,
        keyboard: before.keyboard,
      ));

      before = reads();
      reader.keyboard.move(
        const GlassKeyboard(
          phase: GlassKeyboardPhase.shown,
          restHeight: 336,
          duration: Duration(milliseconds: 250),
        ),
      );
      await tester.pump();
      expect(reads(), (
        window: before.window,
        settings: before.settings,
        keyboard: before.keyboard + 1,
      ));

      before = reads();
      reader.window.change(_innerReport(hingeFlat: true));
      await tester.pump();
      expect(reads(), (
        window: before.window + 1,
        settings: before.settings,
        keyboard: before.keyboard,
      ));
    });

    testWidgets('reads again when the reader says the hinge moved, and '
        'rebuilds nothing when the report is the same', (tester) async {
      final reader = _FakeReader(_innerReport(activeDivisions: [_band]));
      final features = _Features();
      final probe = _Probe();
      await _pump(
        tester,
        Column(children: [features.widget(), probe.widget()]),
        reader: reader,
      );
      expect(features.seen, hasLength(1));

      reader.window.change(
        _innerReport(activeDivisions: [_band], hingeFlat: true),
      );
      await tester.pump();
      expect(features.seen, isEmpty);
      final builds = probe.builds;
      reader.window.change(
        _innerReport(activeDivisions: [_band], hingeFlat: true),
      );
      await tester.pump();
      expect(probe.builds, builds, reason: 'the same report');
    });

    testWidgets('adds the fold half open, as one list while it holds', (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport(activeDivisions: [_band]));
      final features = _Features();
      await _pump(tester, features.widget(), reader: reader);

      final folded = features.seen!;
      expect(folded, _duo.displayFeatures);

      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.resetPadding);
      await tester.pump();
      expect(identical(features.seen, folded), isTrue);

      reader.window.change(_innerReport());
      await tester.pump();
      expect(features.seen, isEmpty);
    });

    testWidgets('a scope above the MediaQuery folds it through the scope '
        'below', (tester) async {
      final reader = _FakeReader(_innerReport(activeDivisions: [_band]));
      final features = _Features();
      await tester.pumpWidget(
        GlassPlatformScopeInternal.configured(
          platformReader: reader.platform,
          child: MediaQuery.fromView(
            view: tester.view,
            child: GlassPlatformScope(child: features.widget()),
          ),
        ),
      );

      expect(features.seen, hasLength(1));
      expect(features.seen!.single.bounds, _band);
    });

    testWidgets('adds no fold where the view already reports one', (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport(activeDivisions: [_band]));
      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(400, 0, 0, 669),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      );
      tester.view.displayFeatures = const [hinge];
      addTearDown(tester.view.resetDisplayFeatures);
      final features = _Features();
      await _pump(tester, features.widget(), reader: reader);

      expect(features.seen, const [hinge]);
    });

    testWidgets('one reads; a scope below hands it its column', (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport());
      final probe = _Probe();
      await _pump(
        tester,
        GlassPlatformScopeInternal.configured(
          barColumnBehavior: GlassBarColumnBehavior.automatic,
          child: probe.widget(),
        ),
        behavior: GlassBarColumnBehavior.disabled,
        reader: reader,
      );

      expect(probe.environment!.horizontalSizeClass, GlassSizeClass.regular);
      expect(reader.window.behaviors, [GlassBarColumnBehavior.automatic]);
    });

    testWidgets("a GlassScope's column reaches the scope that reads", (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport());
      await _pump(
        tester,
        const GlassTestScope(
          barColumnBehavior: GlassBarColumnBehavior.automatic,
          child: SizedBox(),
        ),
        reader: reader,
      );
      expect(reader.window.behaviors, [GlassBarColumnBehavior.automatic]);
    });

    testWidgets('with no scope asking, the column is off', (tester) async {
      final reader = _FakeReader(_innerReport());
      await _pump(
        tester,
        const GlassPlatformScope(child: SizedBox()),
        reader: reader,
      );
      expect(reader.window.behaviors, [GlassBarColumnBehavior.disabled]);
    });

    testWidgets('asks for the column after the frame, and again when it '
        'changes', (tester) async {
      final reader = _FakeReader(_innerReport());
      await _pump(tester, const SizedBox(), reader: reader);
      expect(reader.window.behaviors, [GlassBarColumnBehavior.disabled]);

      await _pump(
        tester,
        const SizedBox(),
        behavior: GlassBarColumnBehavior.automatic,
        reader: reader,
      );
      expect(reader.window.behaviors, [
        GlassBarColumnBehavior.disabled,
        GlassBarColumnBehavior.automatic,
      ]);
    });

    testWidgets('asks again when a column shows', (tester) async {
      final reader = _FakeReader(_innerReport(barColumnSide: null));
      await _pump(tester, const SizedBox(), reader: reader);
      reader.window.change(_innerReport());
      await tester.pump();

      expect(reader.window.behaviors, [
        GlassBarColumnBehavior.disabled,
        GlassBarColumnBehavior.disabled,
      ]);
    });

    testWidgets('asks again when a scope below changes its column or goes', (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport());
      Widget below(GlassBarColumnBehavior? behavior) =>
          GlassPlatformScopeInternal.configured(
            barColumnBehavior: behavior,
            child: const SizedBox(),
          );
      await _pump(
        tester,
        below(GlassBarColumnBehavior.automatic),
        reader: reader,
      );
      await _pump(tester, below(null), reader: reader);
      await _pump(
        tester,
        below(GlassBarColumnBehavior.automatic),
        reader: reader,
      );
      await _pump(tester, const SizedBox(), reader: reader);

      expect(reader.window.behaviors, [
        GlassBarColumnBehavior.automatic,
        GlassBarColumnBehavior.disabled,
        GlassBarColumnBehavior.automatic,
        GlassBarColumnBehavior.disabled,
      ]);
    });

    testWidgets('stops listening when it goes', (tester) async {
      final reader = _FakeReader(_innerReport());
      await _pump(tester, const SizedBox(), reader: reader);
      expect(reader.listened, isTrue);

      await tester.pumpWidget(const SizedBox());
      expect(reader.listened, isFalse);
    });

    testWidgets('on a host with nothing to read it reports no window, and '
        "the motions below still follow Flutter's Reduce Motion live", (
      tester,
    ) async {
      final probe = _Probe();
      bool? reduceMotion;
      await _pump(
        tester,
        Column(
          children: [
            probe.widget(),
            Builder(
              builder: (context) {
                reduceMotion = MotionTraitsOverride.of(context).reduceMotion;
                return const SizedBox();
              },
            ),
          ],
        ),
      );
      expect(probe.report, GlassPlatformReport.none);
      expect(probe.environment!.occlusions, isEmpty);
      expect(reduceMotion, isFalse);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(reduceMotion, isTrue);
    });
  });

  group('the settings', () {
    testWidgets('reach GlassTraits', (tester) async {
      final reader = _FakeReader(_innerReport())..settings.value = _allOn;
      final traits = _Traits();
      await _pump(
        tester,
        MotionTraitsOverride(
          reduceMotion: true,
          child: traits.widget(),
        ),
        reader: reader,
      );

      final seen = traits.seen!;
      expect(seen.reduceTransparency, isTrue);
      expect(seen.showBorders, isTrue);
      expect(seen.prefersCrossFade, isTrue);
      expect(seen.glassSliderPosition, 0.4);
      expect(seen.prefersReducedResourceUsage, isTrue);
    });

    testWidgets('give way to a GlassTraitsOverride', (tester) async {
      final reader = _FakeReader(_innerReport())..settings.value = _allOn;
      final traits = _Traits();
      await _pump(
        tester,
        GlassTraitsOverride(
          data: const GlassTraitsOverrideData(
            reduceTransparency: false,
            glassSliderPosition: 1,
          ),
          child: traits.widget(),
        ),
        reader: reader,
      );

      final seen = traits.seen!;
      expect(seen.reduceTransparency, isFalse);
      expect(seen.glassSliderPosition, 1);
      expect(seen.showBorders, isTrue);
    });

    testWidgets('an unreported cross-fade follows Reduce Motion, a reported '
        'one does not', (tester) async {
      final reader = _FakeReader(_innerReport());
      final traits = _Traits();
      await _pump(
        tester,
        MotionTraitsOverride(
          reduceMotion: true,
          child: traits.widget(),
        ),
        reader: reader,
      );
      expect(traits.seen!.prefersCrossFade, isTrue);

      reader.settings.change(
        const GlassPlatformSettings(prefersCrossFade: false),
      );
      await tester.pump();
      expect(traits.seen!.prefersCrossFade, isFalse);
    });

    testWidgets('are read again when the accessibility features or the '
        'brightness change, and when the app resumes', (tester) async {
      final reader = _FakeReader(_innerReport());
      final traits = _Traits();
      await _pump(tester, traits.widget(), reader: reader);
      expect(traits.seen!.reduceTransparency, isFalse);

      reader.settings.value = const GlassPlatformSettings(
        reduceTransparency: true,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(traits.seen!.reduceTransparency, isTrue);

      reader.settings.value = const GlassPlatformSettings(showBorders: true);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pump();
      expect(traits.seen!.showBorders, isTrue);
      expect(traits.seen!.reduceTransparency, isFalse);

      reader.settings.value = const GlassPlatformSettings(
        reduceHighlighting: true,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(traits.seen!.reduceHighlighting, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(traits.seen!.reduceHighlighting, isTrue);
    });

    testWidgets("a reported Increase Contrast turns on the MediaQuery's, "
        'through a scope below an app MediaQuery too, and never turns '
        "Flutter's off", (tester) async {
      final reader = _FakeReader(_innerReport());
      reader.settings.value = const GlassPlatformSettings(highContrast: true);
      bool? contrast;
      final probe = Builder(
        builder: (context) {
          contrast = MediaQuery.highContrastOf(context);
          return const SizedBox();
        },
      );
      await tester.pumpWidget(
        GlassPlatformScopeInternal.configured(
          platformReader: reader.platform,
          child: MediaQuery.fromView(
            view: tester.view,
            child: GlassPlatformScope(child: probe),
          ),
        ),
      );
      expect(contrast, isTrue);

      reader.settings.change(const GlassPlatformSettings(highContrast: false));
      await tester.pump();
      expect(contrast, isFalse);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(contrast, isTrue);
    });

    testWidgets('a reported Reduce Motion reaches the motions and adds to '
        "Flutter's", (tester) async {
      final reader = _FakeReader(_innerReport());
      bool? reduceMotion;
      await _pump(
        tester,
        Builder(
          builder: (context) {
            reduceMotion = MotionTraitsOverride.of(context).reduceMotion;
            return const SizedBox();
          },
        ),
        reader: reader,
      );
      expect(reduceMotion, isFalse);

      reader.settings.change(const GlassPlatformSettings(reduceMotion: true));
      await tester.pump();
      expect(reduceMotion, isTrue);

      reader.settings.change(const GlassPlatformSettings(reduceMotion: false));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(reduceMotion, isTrue);
    });

    testWidgets('a change rebuilds the traits, a read of the same does not', (
      tester,
    ) async {
      final reader = _FakeReader(_innerReport());
      final traits = _Traits();
      await _pump(tester, traits.widget(), reader: reader);
      expect(traits.seen!.reduceTransparency, isFalse);

      reader.settings.change(_allOn);
      await tester.pump();
      expect(traits.seen!.reduceTransparency, isTrue);
      final builds = traits.builds;

      reader.settings.change(_allOn);
      await tester.pump();
      expect(traits.builds, builds);
    });
  });

  testWidgets("the keyboard is what the platform's notifications say, the "
      'rest height known as it starts to move', (tester) async {
    final reader = _FakeReader(GlassPlatformReport.none)
      ..keyboard.value = GlassKeyboard.hidden;
    final seen = <GlassKeyboard>[];
    await _pump(
      tester,
      Builder(
        builder: (context) {
          seen.add(GlassKeyboard.of(context));
          return const SizedBox();
        },
      ),
      reader: reader,
    );
    expect(seen.last, GlassKeyboard.hidden);
    const showing = GlassKeyboard(
      phase: GlassKeyboardPhase.showing,
      restHeight: 336,
      duration: Duration(milliseconds: 250),
    );
    reader.keyboard.move(showing);
    await tester.pump();
    expect(seen.last, showing);
    expect(seen.last.isVisible, isTrue);
    reader.keyboard.move(
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 336),
    );
    await tester.pump();
    expect(seen.last.phase, GlassKeyboardPhase.shown);
    final builds = seen.length;
    reader.keyboard.move(
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 336),
    );
    await tester.pump();
    expect(seen.length, builds, reason: 'the same report rebuilds nothing');
  });

  testWidgets("the scope's diagnostics say the keyboard follows the view "
      'insets where its reader cannot track it', (tester) async {
    final reader = _FakeReader(_innerReport());
    await _pump(tester, const SizedBox(), reader: reader);
    final state = tester.state(find.byType(GlassPlatformScope));
    expect(
      state.toDiagnosticsNode().toStringDeep(),
      contains('keyboard follows the view insets'),
    );
  });

  testWidgets('the outermost scope alone reads a keyboard of its own, and '
      'reads it once', (tester) async {
    final keyboard = _FakeKeyboard();
    await tester.pumpWidget(
      GlassPlatformScope(
        child: GlassPlatformScopeInternal.configured(
          keyboardReader: keyboard,
          child: const SizedBox(),
        ),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => error.message,
        'message',
        contains('outermost GlassScope alone reads the keyboard'),
      ),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      GlassPlatformScopeInternal.configured(
        keyboardReader: keyboard,
        child: const SizedBox(),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(keyboard.listened, isTrue, reason: 'the outermost scope reads it');
    await tester.pumpWidget(
      GlassPlatformScopeInternal.configured(
        keyboardReader: _FakeKeyboard(),
        child: const SizedBox(),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => error.message,
        'message',
        contains('reads its keyboardReader once'),
      ),
    );
  });

  testWidgets('without a report the keyboard is the bottom view inset', (
    tester,
  ) async {
    late GlassKeyboard seen;
    Widget app(double inset) => MediaQuery(
      data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: inset)),
      child: Builder(
        builder: (context) {
          seen = GlassKeyboard.of(context);
          return const SizedBox();
        },
      ),
    );
    await tester.pumpWidget(app(0));
    expect(seen, GlassKeyboard.hidden);
    await tester.pumpWidget(app(291));
    expect(
      seen,
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 291),
    );
  });

  group("the window's classes", () {
    const compact = GlassSizeClass.compact;
    const regular = GlassSizeClass.regular;
    (GlassFormFactor, GlassSizeClass, GlassSizeClass) classesOf(
      GlassEnvironment environment,
    ) => (
      environment.formFactor,
      environment.horizontalSizeClass,
      environment.verticalSizeClass,
    );

    testWidgets(
      'a MediaQuery below the scope that changes the size changes no class',
      (tester) async {
        const GlassTestWindow('a window', size: Size(1200, 800)).apply(tester);
        final probe = _Probe();
        Future<void> pump({required bool rewritten}) => tester.pumpWidget(
          MediaQuery.fromView(
            view: tester.view,
            child: GlassScope(
              child: Builder(
                builder: (context) => rewritten
                    ? MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(size: const Size(400, 300)),
                        child: probe.widget(),
                      )
                    : probe.widget(),
              ),
            ),
          ),
        );
        final window = defaultTargetPlatform == TargetPlatform.android
            ? GlassFormFactor.tablet
            : GlassFormFactor.desktop;
        await pump(rewritten: false);
        expect(classesOf(probe.environment!), (window, regular, regular));
        await pump(rewritten: true);
        expect(classesOf(probe.environment!), (window, regular, regular));
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }),
    );

    testWidgets('a reader under the scope builds once over a resize within '
        'one class, and again when the class flips', (tester) async {
      const GlassTestWindow('a window', size: Size(1000, 800)).apply(tester);
      var builds = 0;
      late GlassEnvironment seen;
      await tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: GlassScope(
            child: Builder(
              builder: (context) {
                builds++;
                seen = GlassEnvironment.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(builds, 1);
      for (final width in [1010.0, 1100.0, 700.0]) {
        tester.view.physicalSize = Size(width, 800) * 3;
        await tester.pump();
      }
      expect(builds, 1);
      expect(seen.horizontalSizeClass, regular);
      tester.view.physicalSize = const Size(600, 800) * 3;
      await tester.pump();
      expect(builds, 2);
      expect(seen.horizontalSizeClass, compact);
    });

    testWidgets(
      "an override of the form factor alone keeps the window's classes, "
      'under a scope and with none',
      (tester) async {
        const GlassTestWindow('a window', size: Size(800, 450)).apply(tester);
        for (final scoped in [true, false]) {
          final probe = _Probe();
          final posed = GlassEnvironmentOverride(
            formFactor: GlassFormFactor.phone,
            child: probe.widget(),
          );
          await tester.pumpWidget(
            MediaQuery.fromView(
              view: tester.view,
              child: scoped ? GlassScope(child: posed) : posed,
            ),
          );
          expect(
            classesOf(probe.environment!),
            (GlassFormFactor.phone, regular, regular),
            reason: 'scoped: $scoped',
          );
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets('a reader of the environment alone flips from compact to '
        'regular as the view goes from 700 to 1200 wide, below the scope '
        'and with the scope above any MediaQuery', (tester) async {
      const GlassTestWindow('a phone', size: Size(700, 400)).apply(tester);
      for (final below in [true, false]) {
        late GlassEnvironment seen;
        final reader = Builder(
          builder: (context) {
            seen = GlassEnvironment.of(context);
            return const SizedBox();
          },
        );
        tester.view.physicalSize = const Size(700, 400) * 3;
        await tester.pumpWidget(
          below
              ? GlassScope(child: reader)
              : RawView(
                  view: tester.view,
                  child: GlassPlatformScopeInternal.configured(
                    child: MediaQuery.fromView(
                      view: tester.view,
                      child: reader,
                    ),
                  ),
                ),
          wrapWithView: below,
        );
        expect(
          classesOf(seen),
          (GlassFormFactor.phone, compact, compact),
          reason: 'below: $below',
        );
        tester.view.physicalSize = const Size(1200, 400) * 3;
        await tester.pump();
        expect(
          classesOf(seen),
          (GlassFormFactor.phone, regular, compact),
          reason: 'below: $below',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
