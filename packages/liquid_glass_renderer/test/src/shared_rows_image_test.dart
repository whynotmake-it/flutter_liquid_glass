// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the rows
// read copies, which only Impeller draws.
//
// Rows of a list that each tint what lies under them through a color filter
// of their own share one image of the list, scrolled between glass under
// them and glass over them.
@Tags(['composer'])
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _physicalSize = Size(600, 900);
const _step = 2.0;
const _frames = 40;
const _over = Rect.fromLTWH(20, 220, 70, 50);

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

// The largest difference of a color channel between [a] and [b], frames of
// [_physicalSize] at 3 device pixels a point, outside [hole].
int _largestDifferenceOutside(Uint8List a, Uint8List b, Rect hole) {
  final skip = Rect.fromLTRB(
    hole.left * 3,
    hole.top * 3,
    hole.right * 3,
    hole.bottom * 3,
  );
  final width = _physicalSize.width.toInt();
  var largest = 0;
  for (var i = 0; i < a.length; i += 4) {
    final pixel = i ~/ 4;
    if (skip.contains(Offset(pixel % width + 0.5, pixel ~/ width + 0.5))) {
      continue;
    }
    for (var c = 0; c < 3; c++) {
      largest = max(largest, (a[i + c] - b[i + c]).abs());
    }
  }
  return largest;
}

Widget _glass(Rect rect) => Positioned.fromRect(
  rect: rect,
  child: const LiquidGlassLayer(
    child: LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 16),
      child: SizedBox.expand(),
    ),
  ),
);

// Stripes and a glass shape under a list of rows a point apart, each drawn
// through its own tint, and glass over the lower rows. The list draws no
// scrollbar, which desktops fade in by the wall clock.
Widget _scene(ScrollController scroll) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _Stripes())),
      ),
      _glass(const Rect.fromLTWH(100, 40, 90, 120)),
      Positioned.fill(
        child: ScrollConfiguration(
          behavior: const ScrollBehavior().copyWith(scrollbars: false),
          child: ListView.builder(
            controller: scroll,
            itemCount: 80,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 1),
              child: SizedBox(
                height: 30,
                child: LiquidGlassBackdropFilter(
                  effect: const LiquidGlassFilterEffect.image(_tint, reach: 1),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 20.0 + i % 4 * 30,
                      height: 8,
                      child: const ColoredBox(color: Color(0xFFFFFFFF)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      _glass(_over),
    ],
  ),
);

void main() => runSharedRowsImageTests(SubmittedSceneBinding());

/// Shared host/device workload: rows that share an image of their list,
/// against the same rows each reading its own copy in the frame.
void runSharedRowsImageTests(SubmittedSceneCapture binding) {
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  // The list scrolled [_step] a frame for [_frames] frames, each frame's
  // bytes and plan.
  Future<List<(Uint8List, GlassPlan)>> scrolled(WidgetTester tester) async {
    binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    GlassPlan? plan;
    GlassComposer.debugOnPlan = (_, next) => plan = next;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_scene(scroll));
    final frames = <(Uint8List, GlassPlan)>[];
    for (var at = 0; at < _frames; at++) {
      scroll.jumpTo(scroll.offset + _step);
      frames.add((await binding.bytesOf(tester, tester.pump), plan!));
    }
    return frames;
  }

  testWidgets('rows that share an image of their list show what rows that '
      'each read the frame show, and what rows that each hold an image show, '
      'as they scroll past a row, rows coming in and going out', (
    tester,
  ) async {
    final shared = await scrolled(tester);
    ReadForce? Function(GlassRead, int) rows(ReadForce force) =>
        (read, _) => read.lead.ask.pointwise ? force : null;
    debugGlassPolicy = PlanPolicy(forceSource: rows(ReadForce.scene));
    final inFrame = await scrolled(tester);
    debugGlassPolicy = PlanPolicy(forceSource: rows(ReadForce.image));
    final ownImages = await scrolled(tester);

    // Whether a row draws from an image another holds, bought in the frame
    // where [held] is false.
    bool drawnFrom(GlassPlan plan, {required bool held}) => plan.reads.any(
      (read) => switch (read.imageOf?.source) {
        ImageRead(held: final carried) => carried == held,
        _ => false,
      },
    );
    const pastRow = 16;
    expect(
      [for (final (_, plan) in shared) drawnFrom(plan, held: false)],
      contains(isTrue),
    );
    expect(
      [
        for (final (_, plan) in shared.skip(pastRow))
          drawnFrom(plan, held: true),
      ],
      everyElement(isTrue),
      reason: 'past a row, the rows draw from an image held',
    );
    for (final (_, plan) in [...inFrame, ...ownImages]) {
      expect(plan.reads.map((read) => read.imageOf), everyElement(isNull));
    }
    // Under the glass over the rows, rows drawn from images and rows read in
    // the frame differ by up to 4 levels on the host and 10 on a Mac, shared
    // or not: the glass's copy, two device pixels a pixel, draws a row's
    // image where it would replay the row. The nearest pixel of that image
    // lay 33 levels off, and 78 between two images of one row.
    for (var at = 0; at < _frames; at++) {
      expect(
        _largestDifferenceOutside(
          shared[at].$1,
          inFrame[at].$1,
          _over.inflate(2),
        ),
        lessThanOrEqualTo(2),
        reason: 'frame $at',
      );
      if (at == 0) continue;
      for (final other in [inFrame, ownImages]) {
        expect(
          largestDifference(shared[at].$1, other[at].$1),
          lessThanOrEqualTo(10),
          reason: 'frame $at',
        );
      }
    }
  }, skip: skipProperGlassTests);
}
