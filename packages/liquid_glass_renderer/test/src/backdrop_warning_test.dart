// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass is
// drawn as on a device, and fake glass otherwise.
@Tags(['composer'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/backdrop_warning.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  const frost = LiquidGlassFilterEffect.frost(sigma: 6);
  const tint = LiquidGlassFilterEffect.image(
    ColorFilter.matrix(<double>[
      0.5, 0.3, 0.2, 0, 20, //
      0.1, 0.6, 0.2, 0, -10, //
      0.3, 0.3, 0.3, 0, 5, //
      0, 0, 0, 1, 0, //
    ]),
    reach: 0,
  );

  // What the warning says over [frames] frames of [over], or of what
  // [overAt] builds at each frame, on a backdrop that changes every frame.
  Future<List<String>> warningsOver(
    WidgetTester tester,
    Widget? over, {
    Widget Function(int frame)? overAt,
    int frames = backdropWarningFrames * 2,
  }) async {
    useView(tester, const Size(400, 800));
    final printed = <String>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    final shade = ValueNotifier(0);
    addTearDown(shade.dispose);
    // Back before the test ends: Flutter 3.47 checks debugPrint before it
    // runs the tear-downs.
    try {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              ValueListenableBuilder(
                valueListenable: shade,
                builder: (_, value, _) => ColoredBox(
                  color: Color(0xFF000000 | (value % 200) * 0x010101),
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned(
                left: 40,
                top: 300,
                child: ValueListenableBuilder(
                  valueListenable: shade,
                  builder: (_, frame, _) => over ?? overAt!(frame),
                ),
              ),
            ],
          ),
        ),
      );
      for (var i = 1; i < frames; i++) {
        shade.value++;
        await tester.pump();
      }
    } finally {
      debugPrint = print;
    }
    return [
      for (final line in printed)
        if (line.contains('debugWarnLiquidGlassBackdropReads')) line,
    ];
  }

  Widget filtered(LiquidGlassFilterEffect effect) => LiquidGlassBackdropFilter(
    effect: effect,
    child: const SizedBox(width: 200, height: 80),
  );

  testWidgets('glass or a filter that reads the backdrop for a cause the app '
      'controls is named once, a second of frames after it began', (
    tester,
  ) async {
    final turned = Transform.rotate(angle: 0.2, child: filtered(frost));
    expect(
      await warningsOver(tester, turned, frames: backdropWarningFrames - 1),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox());
    final warnings = await warningsOver(tester, turned);
    expect(warnings, hasLength(1));
    expect(warnings.single, contains('rotated, skewed'));
    expect(warnings.single, contains('LiquidGlassBackdropFilter'));

    await tester.pumpWidget(const SizedBox());
    final glass = await warningsOver(
      tester,
      Transform.rotate(
        angle: 0.2,
        child: const SizedBox(
          width: 120,
          height: 50,
          child: LiquidGlassLayer(
            child: LiquidGlass(
              shape: LiquidRoundedSuperellipse(radius: 25),
              child: SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    expect(glass, hasLength(1));
    expect(glass.single, contains('LiquidGlassLayer'));
  }, skip: skipProperGlassTests);

  testWidgets('glass an opacity holds part way is named, and not where its '
      'visibility fades it', (tester) async {
    const glass = SizedBox(
      width: 120,
      height: 50,
      child: LiquidGlassLayer(
        child: LiquidGlass(
          shape: LiquidRoundedSuperellipse(radius: 25),
          child: SizedBox.expand(),
        ),
      ),
    );
    final warnings = await warningsOver(
      tester,
      const Opacity(opacity: 0.5, child: glass),
    );
    expect(warnings, hasLength(1));
    expect(warnings.single, contains('LiquidGlassVisibility'));

    await tester.pumpWidget(const SizedBox());
    expect(
      await warningsOver(
        tester,
        const LiquidGlassVisibility(visibility: 0.5, child: glass),
      ),
      isEmpty,
    );

    await tester.pumpWidget(const SizedBox());
    expect(
      await warningsOver(
        tester,
        Opacity(opacity: 0.5, child: filtered(frost)),
      ),
      isEmpty,
      reason: 'a filter has no visibility of its own to fade by',
    );

    await tester.pumpWidget(const SizedBox());
    expect(
      await warningsOver(
        tester,
        null,
        overAt: (frame) => Opacity(
          opacity: (frame / 30).clamp(0.01, 1),
          child: glass,
        ),
      ),
      isEmpty,
    );
  }, skip: skipProperGlassTests);

  testWidgets('a filter that reads the backdrop now and then, as a stretch '
      'that lets go does, is never named', (tester) async {
    expect(
      await warningsOver(
        tester,
        null,
        overAt: (frame) => Transform.scale(
          scaleX: 1,
          scaleY: frame % 40 == 39 ? 1 : 1.05,
          child: filtered(frost),
        ),
        frames: backdropWarningFrames * 4,
      ),
      isEmpty,
    );
  }, skip: skipProperGlassTests);

  testWidgets('a filter that reads a copy, or the backdrop as the cheaper '
      'way, is never named, nor any read while the warning is off', (
    tester,
  ) async {
    expect(await warningsOver(tester, filtered(frost)), isEmpty);
    await tester.pumpWidget(const SizedBox());
    expect(
      await warningsOver(
        tester,
        Opacity(opacity: 0.5, child: filtered(tint)),
      ),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox());
    debugWarnLiquidGlassBackdropReads = false;
    addTearDown(() => debugWarnLiquidGlassBackdropReads = true);
    expect(
      await warningsOver(
        tester,
        Transform.scale(scaleX: 1, scaleY: 0.9, child: filtered(frost)),
      ),
      isEmpty,
    );
  }, skip: skipProperGlassTests);
}
