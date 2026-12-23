// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the drawing test returns early.
@Tags(['composer'])
library;

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _physicalSize = Size(780, 1082);

// The sheet's glass, and the clip it is drawn under.
const _sheet = Rect.fromLTRB(8, 150, 252, 352);

// A white page with a blue band just above the sheet and rows of text, the
// sheet's glass blurring by 20, or a frost of [frost] where given, under a
// clip of its own bounds.
Widget _scene({double? frost}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFFFFFFF))),
      ),
      const Positioned(
        left: 0,
        top: 100,
        right: 0,
        height: 46,
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFF0050FF))),
      ),
      for (var row = 0; row < 7; row++)
        Positioned(
          left: 12,
          top: 160.0 + row * 28,
          child: const Text(
            'WWWW iiii MMMM',
            style: TextStyle(fontSize: 18, color: Color(0xFF111111)),
          ),
        ),
      Positioned.fromRect(
        rect: _sheet,
        child: RepaintBoundary(
          child: ClipRect(
            child: frost != null
                ? LiquidGlassBackdropFilter(
                    effect: LiquidGlassFilterEffect.frost(sigma: frost),
                    child: const SizedBox.expand(),
                  )
                : RawGlassLayer(
                    settings: const GlassOptics.ios27Regular().copyWith(
                      blur: 20,
                    ),
                    child: const RawGlass(
                      shape: LiquidRoundedSuperellipse(radius: 24),
                      child: SizedBox.expand(),
                    ),
                  ),
          ),
        ),
      ),
    ],
  ),
);

// A grey page with a red line of its own in the first 5 device pixels under
// the clip, which starts two device pixels into the layer the read's copy
// lies in, and glass, or a frost of [frost] where given, under the clip.
Widget _lineScene({required double? frost, required bool line}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(child: ColoredBox(color: Color(0xFFE0E0E0))),
          ),
          if (line)
            Positioned(
              left: _sheet.left,
              top: _sheet.top,
              width: _sheet.width - 10,
              height: 1.5,
              child: const RepaintBoundary(
                child: ColoredBox(color: Color(0xFFFF2000)),
              ),
            ),
          Positioned.fromRect(
            rect: _sheet,
            child: RepaintBoundary(
              child: ClipRect(
                child: frost != null
                    ? LiquidGlassBackdropFilter(
                        effect: LiquidGlassFilterEffect.frost(sigma: frost),
                        child: const SizedBox.expand(),
                      )
                    : RawGlassLayer(
                        settings: const GlassOptics.ios27Regular().copyWith(
                          blur: 20,
                        ),
                        child: const RawGlass(
                          shape: LiquidRoundedSuperellipse(radius: 24),
                          child: SizedBox.expand(),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );

// A pale page with a red line just inside the right edge of [glass], and
// glass blurring by [blur] under a clip of its own bounds.
Widget _edgeScene(Rect glass, double blur) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFB9DAEA))),
      ),
      Positioned.fromRect(
        rect: Rect.fromLTWH(glass.right - 2.6, glass.top + 4, 1.7, 99),
        child: const RepaintBoundary(
          child: ColoredBox(color: Color(0xFFFF2000)),
        ),
      ),
      Positioned.fromRect(
        rect: glass,
        child: RepaintBoundary(
          child: ClipRect(
            child: RawGlassLayer(
              settings: const GlassOptics.ios27Regular().copyWith(blur: blur),
              child: const RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 24),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
);

// A pink page with a grey block, glass over the page with a pill [inner],
// and glass of [outer] blurring by [blur] under a clip of [clip] over both.
Widget _nestedScene({
  required Rect outer,
  required Rect clip,
  required Rect inner,
  required double blur,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFE060F0))),
      ),
      const Positioned(
        left: 210,
        top: 150,
        width: 200,
        height: 120,
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFF707070))),
      ),
      Positioned.fill(
        child: RepaintBoundary(
          child: RawGlassLayer(
            settings: const GlassOptics.ios27Regular(),
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: inner,
                  child: const RawGlass(
                    shape: LiquidRoundedSuperellipse(radius: 14),
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Positioned.fromRect(
        rect: clip,
        child: RepaintBoundary(
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fromRect(
                  rect: outer.shift(-clip.topLeft),
                  child: RawGlassLayer(
                    settings: const GlassOptics.ios27Regular().copyWith(
                      blur: blur,
                    ),
                    child: const RawGlass(
                      shape: LiquidRoundedSuperellipse(radius: 24),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  ),
);

void main() => runClippedImageReadTests(SubmittedSceneBinding());

/// Shared host/device workload.
void runClippedImageReadTests(SubmittedSceneCapture binding) {
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  // The sheet's copy at 4 x 4 device pixels a pixel starts inside the clip in
  // the frame, and its glass reads what lies past the clip mirrored at it,
  // its frost what lies at the clip. An image of the copy held the blue band
  // past the clip, and the sheet showed it at its top from the image alone.
  for (final frost in [null, 4.0]) {
    testWidgets('${frost == null ? 'glass' : 'a frost'} under a clip tighter '
        'than what it reads draws the same from an image of its copy as in '
        'the frame', (tester) async {
      binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      Future<Uint8List> drawn(ReadForce force) async {
        debugGlassPolicy = PlanPolicy(forceSource: (_, _) => force);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_scene(frost: frost));
        final bytes = await binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
        final read = plan!.reads.single;
        expect(read.layout.share, 4);
        expect(read.footprint.top, lessThan(_sheet.top - 5));
        expect(read.layout.layerRect.top, greaterThan(_sheet.top - 1));
        expect(
          read.source,
          force == ReadForce.image ? isA<ImageRead>() : isA<SceneRead>(),
        );
        return bytes;
      }

      final image = await drawn(ReadForce.image);
      final inFrame = await drawn(ReadForce.scene);
      expect(largestDifference(image, inFrame), lessThanOrEqualTo(2));
    }, skip: skipProperGlassTests);
  }

  // The engine leaves out a picture of the page whose bounds miss the clip
  // where the copy lies in its layer: there the copy is a quarter of the
  // screen's size, and the clip cut the copy's first pixels short of the
  // line under it. The frame's glass lost the line, an image of the copy
  // held it, and the glass stepped as it went from one to the other.
  for (final (frost, share) in [(null, 4), (4.0, 4), (8.0, 8)]) {
    testWidgets('${frost == null ? 'glass' : 'a frost of $frost'} under a '
        "clip that starts inside its copy's first pixel shows a line of the "
        'page there in the frame as in an image', (tester) async {
      binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      Future<Uint8List> drawn(ReadForce force, {bool line = true}) async {
        debugGlassPolicy = PlanPolicy(forceSource: (_, _) => force);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_lineScene(frost: frost, line: line));
        final bytes = await binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
        final read = plan!.reads.single;
        expect(read.layout.share, share);
        expect(read.layout.layerRect.top, lessThan(_sheet.top));
        return bytes;
      }

      final image = await drawn(ReadForce.image);
      final inFrame = await drawn(ReadForce.scene);
      final without = await drawn(ReadForce.scene, line: false);
      expect(_largestDifferenceBelow(inFrame, without), greaterThan(8));
      expect(largestDifference(image, inFrame), lessThanOrEqualTo(2));
    }, skip: skipProperGlassTests);
  }

  // Each under a clip that lies a fraction into the screen's pixels. The
  // frame's glass lost its last row (34 levels), where its layer was a hair
  // short of its pixels; was cut by the clip and started a column aside, at
  // a copy of 2 x 2 pixels, where its blur grew what the layer held past it
  // (251); and started a column aside where the rows of its blur's levels,
  // which the clip cut off, grew the layer past what Impeller keeps whole
  // (243). NEAR: Impeller keeps the last layer whole only as it rounds the
  // clip, which it does not for a clip that anti-aliases, so the glass blurs
  // where it lies: by one sigma and with no fill, 6 levels off.
  final cases = [
    ('that ends a fraction into a row', 0.0, 1, 121.8, 13.0, 155.8, 215.6, 4),
    (
      'that blurs at a copy of 2 x 2 pixels',
      20.0,
      2,
      122.0,
      13.0,
      155.8,
      215.6,
      4,
    ),
    (
      'whose blur has no room for its levels',
      20.0,
      1,
      121.7554593975598,
      12.963304611508716,
      155.78698017493093,
      215.63381729091185,
      6,
    ),
  ];
  for (final (name, blur, share, top, left, right, bottom, most) in cases) {
    testWidgets('glass $name under a clip draws in the frame as over its '
        'backdrop', (tester) async {
      binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
      final glass = Rect.fromLTRB(left, top, right, bottom);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      Future<Uint8List> drawn(ReadForce? force) async {
        debugLiquidGlassReadsCopies = force != null;
        debugGlassPolicy = PlanPolicy(
          maxCopyShare: share,
          forceSource: force == null ? null : (_, _) => force,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_edgeScene(glass, blur));
        return binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
      }

      final image = await drawn(ReadForce.image);
      final inFrame = await drawn(ReadForce.scene);
      expect(plan!.reads.single.layout.share, share);
      final backdrop = await drawn(null);
      expect(largestDifference(inFrame, backdrop), lessThanOrEqualTo(most));
      expect(largestDifference(image, inFrame), lessThanOrEqualTo(4));
    }, skip: skipProperGlassTests);
  }

  // A copy coarser than Impeller draws is drawn finer and halved to its
  // pixels, and an image of it was only as big as the copy: Impeller cut what
  // the copy held before its halvings at the image's edge, and the frost kept
  // a part of what it held and left the rest of the sheet sharp (190 and 177
  // levels). The screen leaves room past the sheet: its edge, off the copy's
  // pixels, is another matter.
  const awayFromEdges = Size(1080, 1382);
  for (final (frost, share) in [(8.0, 8), (12.0, 16)]) {
    testWidgets('a frost of $frost draws the same from an image of its copy '
        'of $share x $share pixels as in the frame', (tester) async {
      binding.captureView(tester, awayFromEdges, devicePixelRatio: 3);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      Future<Uint8List> drawn(ReadForce force) async {
        debugGlassPolicy = PlanPolicy(forceSource: (_, _) => force);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_scene(frost: frost));
        return binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
      }

      final image = await drawn(ReadForce.image);
      expect(plan!.reads.single.layout.share, share);
      final inFrame = await drawn(ReadForce.scene);

      expect(largestDifference(image, inFrame), lessThanOrEqualTo(4));
    }, skip: skipProperGlassTests);
  }

  // The clip cuts the layer of the outer glass's copy, or the copy holds
  // less of the screen than its box in the frame, and the glass that copy
  // holds reaches past what it holds, so its own layer was cut too: it
  // started at the cut instead of its own pixels, and the pill bulged
  // through the outer glass's rim (59 levels), or under a copy of 2 x 2
  // pixels lay 31 levels off its backdrop.
  final nestedCases = [
    (
      "at the screen's pixels",
      0.0,
      1,
      const Rect.fromLTRB(87, 215.1, 353, 330.7),
      const Rect.fromLTRB(82.6, 210.7, 357.4, 335),
      const Rect.fromLTRB(230.2, 208.5, 312.7, 238.6),
    ),
    (
      'at 2 x 2 pixels',
      4.0,
      2,
      const Rect.fromLTRB(43.8, 37.1, 364.9, 124.8),
      const Rect.fromLTRB(51.1, 44.4, 357.6, 117.5),
      const Rect.fromLTRB(265.1, 37.9, 318.3, 68.2),
    ),
  ];
  for (final (name, blur, share, outer, clip, inner) in nestedCases) {
    testWidgets('glass under a clip draws the glass its copy $name holds '
        'past the clip as over its backdrop', (tester) async {
      binding.captureView(tester, _physicalSize, devicePixelRatio: 2);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      Future<Uint8List> drawn(ReadForce? force) async {
        debugLiquidGlassReadsCopies = force != null;
        debugGlassPolicy = PlanPolicy(
          maxCopyShare: share,
          forceSource: force == null ? null : (_, _) => force,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _nestedScene(outer: outer, clip: clip, inner: inner, blur: blur),
        );
        return binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
      }

      final image = await drawn(ReadForce.image);
      final inFrame = await drawn(ReadForce.scene);
      final holding = plan!.reads.singleWhere(
        (read) => read.nested.isNotEmpty,
      );
      expect(holding.layout.share, share);
      final backdrop = await drawn(null);
      expect(largestDifference(image, inFrame), lessThanOrEqualTo(4));
      expect(largestDifference(inFrame, backdrop), lessThanOrEqualTo(4));
    }, skip: skipProperGlassTests);
  }
  // Each glass blurs by 28 points under a clip that cuts the level rows of
  // its copy of 2 x 2 pixels (at 20 they fit), so Impeller blurs the copy
  // where it lies, and an image of the copy blurs it so too. The blur grows
  // past the copy it blurs: in one image of both copies, the second one's
  // blur painted over the first's edge, and the first glass showed the
  // second's band (152 levels).
  testWidgets('glass whose images of copies Impeller blurs share one image '
      'draws as their copies in the frame do', (tester) async {
    binding.captureView(tester, _physicalSize, devicePixelRatio: 2.625);
    GlassPlan? plan;
    GlassComposer.debugOnPlan = (_, next) => plan = next;
    const first = Rect.fromLTRB(136, 81.5, 289.3, 163.2);
    final second = first.shift(const Offset(0, 120));

    Future<Uint8List> drawn(ReadForce force) async {
      debugGlassPolicy = PlanPolicy(
        maxCopyShare: 2,
        forceSource: (_, _) => force,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_blurredPairScene(first, second));
      return binding.bytesOf(tester, () async {
        binding.scheduleFrame();
        await tester.pump();
      });
    }

    final image = await drawn(ReadForce.image);
    final reads = plan!.reads;
    expect(reads, hasLength(2));
    for (final read in reads) {
      expect(read.layout.share, 2);
      expect(read.inFrame!.blursInPlace, isTrue);
      expect(read.source, isA<ImageRead>());
    }
    final [a, b] = [
      for (final glass
          in tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .toSet())
        glass.debugImageCopy!.image,
    ];
    expect(a.isCloneOf(b), isTrue);
    final inFrame = await drawn(ReadForce.scene);
    expect(largestDifference(image, inFrame), lessThanOrEqualTo(4));
  }, skip: skipProperGlassTests);
}

// The largest channel difference between two frames of [_physicalSize] in
// the first rows under the sheet's top, clear of its corners.
int _largestDifferenceBelow(Uint8List a, Uint8List b) {
  final width = _physicalSize.width.toInt();
  var largest = 0;
  for (var y = _sheet.top.toInt() * 3; y < (_sheet.top.toInt() + 12) * 3; y++) {
    for (
      var x = (_sheet.left.toInt() + 30) * 3;
      x < (_sheet.right.toInt() - 30) * 3;
      x++
    ) {
      final at = (y * width + x) * 4;
      for (var c = 0; c < 3; c++) {
        largest = max(largest, (a[at + c] - b[at + c]).abs());
      }
    }
  }
  return largest;
}

// A white page with a red band under [first] and a blue band under
// [second], each under glass blurring by 20 a little past a clip of its own.
Widget _blurredPairScene(Rect first, Rect second) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFFFFFFF))),
      ),
      for (final (clip, color) in [
        (first, const Color(0xFFFF2000)),
        (second, const Color(0xFF0050FF)),
      ]) ...[
        Positioned.fromRect(
          rect: Rect.fromLTRB(0, clip.top + 20, 400, clip.bottom - 20),
          child: RepaintBoundary(child: ColoredBox(color: color)),
        ),
        Positioned.fromRect(
          rect: clip,
          child: RepaintBoundary(
            child: ClipRect(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fromRect(
                    rect: clip.inflate(5.6).shift(-clip.topLeft),
                    child: RawGlassLayer(
                      settings: const GlassOptics.ios27Regular().copyWith(
                        blur: 28,
                      ),
                      child: const RawGlass(
                        shape: LiquidRoundedSuperellipse(radius: 24),
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  ),
);
