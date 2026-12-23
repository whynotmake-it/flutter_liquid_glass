// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the rows
// read copies, which only Impeller draws.
//
// Rows of a list that each tint what lies under them through a color filter
// of their own, as an app's own row fill does, scrolled over glass and a
// label painted under the list.
@Tags(['composer'])
library;

import 'dart:math';
import 'dart:typed_data';

import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _physicalSize = Size(600, 900);
const _label = Rect.fromLTWH(30, 160, 140, 24);
const _step = 2.0;
const _frames = 40;

const _tint = ColorFilter.matrix(<double>[
  0.8, 0, 0, 0, 30, //
  0, 0.8, 0, 0, 30, //
  0, 0, 0.8, 0, 30, //
  0, 0, 0, 1, 0, //
]);

class _Stripes extends CustomPainter {
  const _Stripes();

  static const _colors = [
    Color(0xFFE53935),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF212121),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var row = 0; row * 13.0 < size.height; row++) {
      canvas.drawRect(
        Rect.fromLTWH(0, row * 13.0, size.width, 13),
        Paint()..color = _colors[row % _colors.length],
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes old) => false;
}

// A tint as wide as [_tint] that reads past the pixel it draws, so that its
// copy holds all that lies under its row.
final _tintAround = ImageFilter.compose(
  outer: _tint,
  inner: ImageFilter.blur(sigmaX: 0.01, sigmaY: 0.01),
);

// Stripes, glass over them where [glass], and a label, all under a list of
// rows a point apart that each draw through [filter], every other one with
// a switch's glass of its own where [glassRows].
Widget _scene(
  ScrollController scroll, {
  required bool glass,
  required ImageFilter filter,
  required bool glassRows,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _Stripes())),
      ),
      if (glass)
        const Positioned.fill(
          child: LiquidGlassLayer(
            child: LiquidGlass(
              shape: LiquidRoundedSuperellipse(radius: 24),
              child: SizedBox.expand(),
            ),
          ),
        ),
      Positioned.fromRect(
        rect: _label,
        child: const RepaintBoundary(
          child: ColoredBox(color: Color(0xFF1E88E5)),
        ),
      ),
      Positioned.fill(
        child: ListView.builder(
          controller: scroll,
          itemCount: 80,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 1),
            child: SizedBox(
              height: 30,
              child: LiquidGlassBackdropFilter(
                effect: LiquidGlassFilterEffect.image(filter, reach: 1),
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 20.0 + i % 4 * 30,
                        height: 8,
                        child: const ColoredBox(color: Color(0xFFFFFFFF)),
                      ),
                    ),
                    if (glassRows && i.isOdd)
                      const Positioned(
                        right: 8,
                        top: 7,
                        width: 30,
                        height: 16,
                        child: LiquidGlassLayer(
                          child: LiquidGlass(
                            shape: LiquidRoundedSuperellipse(radius: 8),
                            child: SizedBox.expand(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
);

void main() {
  final binding = SubmittedSceneBinding();

  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() => GlassComposer.debugOnPlan = null);

  // The list scrolled [_step] a frame for [_frames] frames, each frame's plan
  // handed to [frame] with the frame's bytes where [capture] asks for them.
  Future<List<Uint8List>> scrolled(
    WidgetTester tester, {
    bool glass = true,
    ImageFilter filter = _tint,
    bool glassRows = false,
    void Function(int frame, GlassPlan plan)? frame,
    bool Function(int frame)? capture,
  }) async {
    binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    GlassPlan? plan;
    GlassComposer.debugOnPlan = (_, next) => plan = next;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _scene(scroll, glass: glass, filter: filter, glassRows: glassRows),
    );
    final bytes = <Uint8List>[];
    for (var at = 0; at < _frames; at++) {
      scroll.jumpTo(scroll.offset + _step);
      if (capture?.call(at) ?? false) {
        bytes.add(await binding.bytesOf(tester, tester.pump));
      } else {
        await tester.pump();
      }
      frame?.call(at, plan!);
    }
    return bytes;
  }

  for (final glassRows in [false, true]) {
    final withGlass = glassRows
        ? ', every other one with glass of its own'
        : '';

    testWidgets('rows that each tint through a color filter keep the images '
        'of their copies as the list scrolls by more than a row$withGlass', (
      tester,
    ) async {
      var last = const <Object, GlassRead>{};
      var kept = 0;
      var underList = 0;
      var held = 0;
      await scrolled(
        tester,
        glassRows: glassRows,
        frame: (at, plan) {
          final reads = {
            for (final read in plan.reads)
              if (read.lead.ask.pointwise) read.lead.id: read,
          };
          final list = reads.values.map((read) => read.lead.order).reduce(min);
          if (at >= 10) {
            for (final MapEntry(key: id, value: read) in reads.entries) {
              if (!last.containsKey(id)) continue;
              kept++;
              if (read.lead.copyFloorMoved || read.lead.copyFloor >= list) {
                continue;
              }
              underList++;
              if (read.source case ImageRead(held: true)) held++;
              expect(
                read.changed,
                isFalse,
                reason:
                    'frame $at: a row whose copy holds what lies under the '
                    'list, as it did, reads what it read, whatever its '
                    'neighbours move',
              );
            }
          }
          last = reads;
        },
      );
      expect(underList, greaterThan(kept ~/ 2));
      expect(held, greaterThan(underList * 3 ~/ 4));
    }, skip: skipProperGlassTests);

    testWidgets('glass under rows that each tint through a color filter reads '
        'an image from the first frame, so the rows show it as rows that read '
        'past their pixels show glass reading an image$withGlass', (
      tester,
    ) async {
      bool everyThird(int at) => at % 3 == 0;
      bool readsImage(GlassPlan plan) => plan.reads.first.source is ImageRead;
      final glassImages = <bool>[];
      final rows = await scrolled(
        tester,
        glassRows: glassRows,
        capture: everyThird,
        frame: (at, plan) {
          if (everyThird(at)) glassImages.add(readsImage(plan));
        },
      );
      bool overLabel(GlassRead read) =>
          read.lead.ask.look.glass != null &&
          read.footprint.contains(_label.center);
      debugGlassPolicy = debugGlassPolicy.copyWith(
        forceSource: (read, _) => overLabel(read) ? ReadForce.image : null,
      );
      final aroundImages = <bool>[];
      final around = await scrolled(
        tester,
        glassRows: glassRows,
        filter: _tintAround,
        capture: everyThird,
        frame: (at, plan) {
          if (everyThird(at)) aroundImages.add(readsImage(plan));
        },
      );
      expect(aroundImages, everyElement(isTrue));
      for (var i = 0; i < rows.length; i++) {
        expect(
          largestDifference(rows[i], around[i]),
          lessThanOrEqualTo(6),
          reason: 'frame ${i * 3}',
        );
      }
      expect(glassImages, everyElement(isTrue));
    }, skip: skipProperGlassTests);
  }

  testWidgets('a row that scrolls over a label painted under the list shows '
      'it through its tint, as the backdrop does', (tester) async {
    bool everyThird(int at) => at % 3 == 0;
    final copies = await scrolled(tester, glass: false, capture: everyThird);
    debugLiquidGlassReadsCopies = false;
    final backdrop = await scrolled(tester, glass: false, capture: everyThird);
    for (var i = 0; i < copies.length; i++) {
      expect(
        largestDifference(copies[i], backdrop[i]),
        lessThanOrEqualTo(2),
        reason: 'frame ${i * 3}',
      );
    }
  }, skip: skipProperGlassTests);
}
