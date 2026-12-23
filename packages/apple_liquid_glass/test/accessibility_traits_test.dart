import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

late GlassTraits _seen;

Widget _probe({
  bool reduceMotion = false,
  bool? prefersCrossFade,
  bool? showBorders,
  Widget? child,
}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduceMotion),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassTraitsOverride(
        data: GlassTraitsOverrideData(
          prefersCrossFade: prefersCrossFade,
          showBorders: showBorders,
        ),
        child: Builder(
          builder: (context) {
            _seen = GlassTraits.of(context);
            return child ?? const SizedBox();
          },
        ),
      ),
    ),
  ),
);

void main() {
  setUp(() => MotionTraits.debugPlatformOverride = null);
  tearDown(() => MotionTraits.debugPlatformOverride = null);

  testWidgets('prefer cross-fade follows Reduce Motion unless an override '
      'says otherwise', (tester) async {
    await tester.pumpWidget(_probe());
    expect(_seen.prefersCrossFade, isFalse);
    await tester.pumpWidget(_probe(reduceMotion: true));
    expect(_seen.prefersCrossFade, isTrue);
    await tester.pumpWidget(
      _probe(reduceMotion: true, prefersCrossFade: false),
    );
    expect(_seen.prefersCrossFade, isFalse);
    await tester.pumpWidget(_probe(reduceMotion: true, prefersCrossFade: true));
    expect(_seen.prefersCrossFade, isTrue);
    await tester.pumpWidget(_probe(prefersCrossFade: true));
    expect(
      _seen.prefersCrossFade,
      isFalse,
      reason: 'cross-fade is a part of Reduce Motion',
    );
  });

  testWidgets('a nested override keeps the outer one where it says nothing, '
      'and an override beats the platform', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: GlassTraitsOverride(
          data: const GlassTraitsOverrideData(
            showBorders: true,
            reduceHighlighting: true,
          ),
          child: GlassTraitsOverride(
            data: const GlassTraitsOverrideData(
              reduceHighlighting: false,
              glassSliderPosition: 0.4,
            ),
            child: Builder(
              builder: (context) {
                _seen = GlassTraits.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    expect(_seen.showBorders, isTrue);
    expect(_seen.reduceHighlighting, isFalse);
    expect(_seen.glassSliderPosition, 0.4);
    expect(_seen.reduceTransparency, isFalse);
    expect(
      const GlassPlatformSettings(showBorders: true).merge(
        const GlassPlatformSettings(
          showBorders: false,
          reduceTransparency: true,
        ),
      ),
      const GlassPlatformSettings(showBorders: true, reduceTransparency: true),
    );
  });

  testWidgets('Show Borders draws a hairline around a glass body', (
    tester,
  ) async {
    Widget surface({bool? borders}) => _probe(
      showBorders: borders,
      child: const Center(
        child: GlassSurface(child: SizedBox(width: 100, height: 44)),
      ),
    );
    await tester.pumpWidget(surface());
    expect(_seen.showBorders, isFalse);
    final plain = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.foregroundPainter != null,
    );
    expect(plain, findsNothing);
    await tester.pumpWidget(surface(borders: true));
    expect(_seen.showBorders, isTrue);
    expect(plain, findsOneWidget);
  });

  testWidgets("Show Borders draws the native label, not an app's scheme", (
    tester,
  ) async {
    await tester.pumpWidget(
      _probe(
        showBorders: true,
        child: const GlassTheme(
          data: GlassThemeData(
            colorScheme: GlassColorScheme(
              label: GlassDynamicColor.withBrightness(
                color: Color(0xFFFF0000),
                darkColor: Color(0xFFFF0000),
              ),
            ),
          ),
          child: Center(
            child: GlassSurface(child: SizedBox(width: 100, height: 44)),
          ),
        ),
      ),
    );
    final border = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.foregroundPainter != null,
    );
    final painter = tester.widget<CustomPaint>(border).foregroundPainter!;
    final label = GlassColors.label.color;
    expect(
      (Canvas canvas) => painter.paint(canvas, tester.getSize(border)),
      paints..path(color: label.withValues(alpha: label.a * 0.35)),
    );
  });

  test('copyWith sets the given fields and keeps the rest, and merge keeps '
      'its own over the other', () {
    const base = GlassTraitsOverrideData(
      brightness: Brightness.dark,
      boldText: true,
    );
    expect(
      base.copyWith(boldText: false, glassSliderPosition: 0.5),
      const GlassTraitsOverrideData(
        brightness: Brightness.dark,
        boldText: false,
        glassSliderPosition: 0.5,
      ),
    );
    expect(
      const GlassTraitsOverrideData(boldText: false).merge(base),
      const GlassTraitsOverrideData(
        brightness: Brightness.dark,
        boldText: false,
      ),
    );
    expect(base.merge(null), same(base));
  });

  testWidgets('a traits reader builds once while the keyboard moves the '
      "view's insets from 0 to 300", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    addTearDown(tester.view.resetViewInsets);
    var builds = 0;
    final reader = Builder(
      builder: (context) {
        GlassTraits.of(context);
        builds++;
        return const SizedBox();
      },
    );
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassScope(child: reader),
      ),
    );
    final ratio = tester.view.devicePixelRatio;
    for (var inset = 30.0; inset <= 300; inset += 30) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset * ratio);
      await tester.pump();
    }
    final media = find.ancestor(
      of: find.byWidget(reader),
      matching: find.byType(MediaQuery),
    );
    expect(tester.widget<MediaQuery>(media.first).data.viewInsets.bottom, 300);
    expect(builds, 1);
  });
}
