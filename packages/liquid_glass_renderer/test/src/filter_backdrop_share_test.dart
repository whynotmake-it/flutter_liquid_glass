import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/composer_install.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';

import 'submitted_scene_binding.dart';

final _effect = LiquidGlassFilterEffect.image(
  ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
  reach: 12,
);

Widget _filter({BackdropKey? key, bool grouped = false}) => SizedBox.square(
  dimension: 60,
  child: grouped
      ? LiquidGlassBackdropFilter.grouped(
          effect: _effect,
          child: const SizedBox.expand(),
        )
      : LiquidGlassBackdropFilter(
          effect: _effect,
          backdropGroupKey: key,
          child: const SizedBox.expand(),
        ),
);

// Two filters over a painted page, side by side or the second over the
// first, scaled by [scale] about their middle.
Widget _scene(
  Widget Function() filter, {
  bool overlap = false,
  double scale = 1,
  BackdropKey? group,
  Widget Function(Widget filter)? around,
}) {
  Widget each() => around?.call(filter()) ?? filter();
  final page = Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xFF3366AA)),
      Center(
        child: Transform.scale(
          scale: scale,
          child: SizedBox(
            width: 200,
            height: 100,
            child: Stack(
              children: [
                const Positioned(
                  left: 30,
                  top: 30,
                  width: 140,
                  height: 40,
                  child: ColoredBox(color: Color(0xFFEECC22)),
                ),
                Positioned(left: 10, top: 20, child: each()),
                Positioned(left: overlap ? 40 : 120, top: 20, child: each()),
              ],
            ),
          ),
        ),
      ),
    ],
  );
  return Directionality(
    textDirection: TextDirection.ltr,
    child: group == null
        ? page
        : BackdropGroup(backdropKey: group, child: page),
  );
}

void main() {
  final binding = SubmittedSceneBinding();

  LiquidGlassFrameReport? report;
  void hear(LiquidGlassFrameReport next) => report = next;
  setUp(() {
    LiquidGlassFrameReports.addListener(hear);
    addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
  });

  Future<List<int?>> idsOf(WidgetTester tester, Widget scene) async {
    await tester.pumpWidget(scene);
    await tester.pump();
    return [...binding.backdropIds];
  }

  int? backdropsCounted() => report?.work[LiquidGlassPassKind.backdrop]?.passes;

  group('filters with no composer', () {
    setUp(() {
      if (!debugGlassComposerInstalled) return;
      debugUninstallGlassComposer();
      addTearDown(installLiquidGlassComposer);
    });

    testWidgets('made with grouped under a BackdropGroup push one backdrop', (
      tester,
    ) async {
      final ids = await idsOf(
        tester,
        _scene(() => _filter(grouped: true), group: BackdropKey()),
      );
      expect(ids, [isNotNull, isNotNull]);
      expect(ids.first, ids.last);
    });

    testWidgets('given one backdropGroupKey push one backdrop', (
      tester,
    ) async {
      final key = BackdropKey();
      final ids = await idsOf(tester, _scene(() => _filter(key: key)));
      expect(ids, [isNotNull, isNotNull]);
      expect(ids.first, ids.last);
    });

    testWidgets('given neither read a backdrop each, under a BackdropGroup '
        'too', (tester) async {
      final ids = await idsOf(tester, _scene(_filter, group: BackdropKey()));
      expect(ids, [null, null]);
    });
  });

  group('filters planned by the composer', () {
    GlassPlan? plan;
    setUp(() {
      GlassComposer.debugOnPlan = (_, next) => plan = next;
      addTearDown(() => GlassComposer.debugOnPlan = null);
    });

    List<ReadSource> sources() => [
      for (final read in plan!.reads) read.source,
    ];

    testWidgets('that read the backdrop count the work of what the clips '
        'around them leave', (tester) async {
      await tester.pumpWidget(
        Center(
          child: ClipRect(
            child: SizedBox.square(
              dimension: 100,
              child: OverflowBox(
                maxHeight: 4000,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 100,
                  height: 4000,
                  child: LiquidGlassBackdropFilter(
                    effect: _effect,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final dpr = tester.view.devicePixelRatio;
      expect(
        report?.work[LiquidGlassPassKind.glass]?.pixels,
        closeTo(100 * 100 * dpr * dpr, 100 * dpr * 2),
      );
    }, tags: 'composer');

    for (final copies in [false, true]) {
      testWidgets('that read the backdrop side by side share the one the '
          'plan gives them, any key of their own aside (copies=$copies)', (
        tester,
      ) async {
        debugLiquidGlassReadsCopies = copies;
        final ids = await idsOf(
          tester,
          _scene(() => _filter(key: BackdropKey()), scale: 0.96),
        );
        expect(sources(), [
          isA<BackdropRead>().having((read) => read.group, 'group', isNotNull),
          isA<BackdropRead>().having((read) => read.group, 'group', isNotNull),
        ]);
        expect(ids, [isNotNull, isNotNull]);
        expect(ids.first, ids.last);
      }, tags: 'composer');

      testWidgets('read a backdrop of their own in layers of their own '
          '(copies=$copies)', (tester) async {
        debugLiquidGlassReadsCopies = copies;
        final ids = await idsOf(
          tester,
          _scene(
            _filter,
            scale: 0.96,
            around: (filter) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAliasWithSaveLayer,
              child: filter,
            ),
          ),
        );
        expect(sources(), [
          isA<BackdropRead>().having((read) => read.group, 'group', isNull),
          isA<BackdropRead>().having((read) => read.group, 'group', isNull),
        ]);
        expect(ids, [null, null]);
        expect(backdropsCounted(), 2);
      }, tags: 'composer');

      testWidgets('read a backdrop of their own where one reads what the '
          'other draws, a BackdropGroup aside (copies=$copies)', (
        tester,
      ) async {
        debugLiquidGlassReadsCopies = copies;
        final ids = await idsOf(
          tester,
          _scene(
            () => _filter(grouped: true),
            scale: 0.96,
            overlap: true,
            group: BackdropKey(),
          ),
        );
        expect(sources(), [
          isA<BackdropRead>().having((read) => read.group, 'group', isNull),
          isA<BackdropRead>().having((read) => read.group, 'group', isNull),
        ]);
        expect(ids, [null, null]);
      }, tags: 'composer');
    }
  });
}
