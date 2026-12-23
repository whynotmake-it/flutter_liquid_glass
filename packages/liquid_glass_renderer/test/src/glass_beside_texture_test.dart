// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the glass
// reads copies, which only Impeller draws.
//
// The engine draws the last scene again for each frame of a video or a camera
// and tells the app of none, so what glass does in the app's last frame it
// does in all of them.
@Tags(['composer'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const _view = Size(400, 600);

Widget _glass(
  double top, {
  double left = 40,
  double width = 200,
  double height = 80,
  double opacity = 1,
}) => Positioned(
  left: left,
  top: top,
  width: width,
  height: height,
  child: Opacity(
    opacity: opacity,
    child: const RawGlassLayer(
      settings: GlassOptics.ios27Regular(),
      child: RawGlass(
        shape: LiquidRoundedSuperellipse(radius: 24),
        child: SizedBox.expand(),
      ),
    ),
  ),
);

class _Clock(final ValueNotifier<int> at) extends CustomPainter {
  this : super(repaint: at);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()..color = Color(0xFF000000 + at.value * 40),
  );

  @override
  bool shouldRepaint(_Clock old) => old.at != at;
}

Widget _page(
  List<Widget> glass, {
  bool freeze = false,
  ValueNotifier<int>? clock,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(child: ColoredBox(color: Color(0xFF80A040))),
      Positioned(
        left: 0,
        top: 0,
        width: 400,
        height: 200,
        child: Texture(textureId: 7, freeze: freeze),
      ),
      if (clock != null)
        Positioned(
          left: 60,
          top: 400,
          child: RepaintBoundary(
            child: CustomPaint(
              size: const Size(80, 30),
              painter: _Clock(clock),
            ),
          ),
        ),
      ...glass,
    ],
  ),
);

void main() {
  late LiquidGlassFrameReport report;
  void hear(LiquidGlassFrameReport heard) => report = heard;
  setUp(() {
    debugLiquidGlassReadsCopies = true;
    LiquidGlassFrameReports.addListener(hear);
  });
  tearDown(() => LiquidGlassFrameReports.removeListener(hear));

  Future<int> settle(WidgetTester tester) async {
    var frames = 0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      frames++;
      expect(frames, lessThanOrEqualTo(PlanPolicy.settleFrames));
    }
    return frames;
  }

  Set<LiquidGlassReadSource> sources() => {
    for (final read in report.reads) read.source,
  };

  testWidgets('glass beside a video settles once the app draws no more', (
    tester,
  ) async {
    useView(tester, _view * 3, pixelRatio: 3);
    final clock = ValueNotifier(0);
    addTearDown(clock.dispose);
    await tester.pumpWidget(_page([_glass(380), _glass(100)], clock: clock));
    for (var i = 0; i < 3; i++) {
      clock.value++;
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(report.reads.single.glassCount, 2, reason: '$report');
    expect(await settle(tester), greaterThan(PlanPolicy.stepFrames));
    final [still, live] = report.reads;
    expect(still.source, LiquidGlassReadSource.heldImage, reason: '$report');
    expect(still.passes, 0);
    expect(live.source, LiquidGlassReadSource.scene, reason: '$report');
  }, skip: skipProperGlassTests);

  testWidgets('a page with no video asks for no frame', (tester) async {
    useView(tester, _view * 3, pixelRatio: 3);
    await tester.pumpWidget(_page([_glass(380), _glass(100)], freeze: true));
    expect(tester.binding.hasScheduledFrame, isFalse);
  }, skip: skipProperGlassTests);

  testWidgets('glass over a clock beside a video keeps no app awake', (
    tester,
  ) async {
    useView(tester, _view * 3, pixelRatio: 3);
    final clock = ValueNotifier(0);
    addTearDown(clock.dispose);
    await tester.pumpWidget(_page([_glass(380), _glass(100)], clock: clock));
    var asked = 0;
    for (var tick = 0; tick < 40; tick++) {
      clock.value++;
      await tester.pump(const Duration(milliseconds: 16));
      for (var i = 0; i < 5 && tester.binding.hasScheduledFrame; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        asked++;
      }
    }
    expect(asked, lessThanOrEqualTo(PlanPolicy.settleFrames));
    expect(tester.binding.hasScheduledFrame, isFalse);
  }, skip: skipProperGlassTests);

  testWidgets('glass settles again after each change of the page', (
    tester,
  ) async {
    useView(tester, _view * 3, pixelRatio: 3);
    final clock = ValueNotifier(0);
    addTearDown(clock.dispose);
    await tester.pumpWidget(_page([_glass(380), _glass(100)], clock: clock));
    await settle(tester);
    for (var change = 0; change < 2; change++) {
      clock.value++;
      await tester.pump(const Duration(milliseconds: 16));
      expect(report.reads.first.source, LiquidGlassReadSource.scene);
      expect(await settle(tester), lessThan(PlanPolicy.stepFrames));
      expect(
        report.reads.first.source,
        LiquidGlassReadSource.heldImage,
        reason: '$report',
      );
    }
  }, skip: skipProperGlassTests);

  testWidgets('glass on a card over the video settles', (tester) async {
    useView(tester, _view * 3, pixelRatio: 3);
    await tester.pumpWidget(
      _page([
        const Positioned(
          left: 150,
          top: 0,
          width: 250,
          height: 200,
          child: OpaqueGround(color: Color(0xFF204080)),
        ),
        _glass(60, left: 10, width: 100),
        _glass(60, left: 230, width: 100),
      ]),
    );
    await settle(tester);
    expect(sources(), {
      LiquidGlassReadSource.scene,
      LiquidGlassReadSource.heldImage,
    }, reason: '$report');
  }, skip: skipProperGlassTests);

  testWidgets('a clock that ticks beside a video asks for few frames', (
    tester,
  ) async {
    useView(tester, _view * 3, pixelRatio: 3);
    final clock = ValueNotifier(0);
    addTearDown(clock.dispose);
    await tester.pumpWidget(_page([_glass(380), _glass(100)], clock: clock));
    await settle(tester);
    const windows = 3;
    final seconds = PlanPolicy.settleWindow.inSeconds * windows;
    var asked = 0;
    for (var second = 0; second < seconds; second++) {
      clock.value++;
      await tester.pump(const Duration(milliseconds: 20));
      for (var i = 1; i < 50; i++) {
        if (tester.binding.hasScheduledFrame) {
          await tester.pump(const Duration(milliseconds: 20));
          asked++;
        } else {
          await tester.binding.delayed(const Duration(milliseconds: 20));
        }
      }
    }
    expect(asked, greaterThan(PlanPolicy.settleFrames));
    expect(asked, lessThanOrEqualTo(PlanPolicy.settleFrames * windows));
  }, skip: skipProperGlassTests);

  testWidgets('no image holds a frame of the video', (tester) async {
    useView(tester, _view * 3, pixelRatio: 3);
    await tester.pumpWidget(
      _page([_glass(380, opacity: 0.5), _glass(100, opacity: 0.5)]),
    );
    expect(sources(), {
      LiquidGlassReadSource.image,
      LiquidGlassReadSource.backdrop,
    });

    await tester.pumpWidget(
      _page([
        _glass(150, height: 160),
        _glass(250, height: 40, opacity: 0.5),
      ]),
    );
    await settle(tester);
    expect(sources(), {
      LiquidGlassReadSource.scene,
      LiquidGlassReadSource.backdrop,
    });
  }, skip: skipProperGlassTests);
}
