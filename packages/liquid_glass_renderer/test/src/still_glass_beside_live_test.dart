// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the glass
// reads copies, which only Impeller draws.
//
// Glass over a video, a map or a clock is drawn again in every frame. Glass
// beside it that stands is not, though the two shared a read at first.
@Tags(['composer'])
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const _view = Size(320, 640);
const _key = ValueKey('page');
const _cards = 4;

class _Video extends CustomPainter {
  _Video(this.at) : super(repaint: at);

  final ValueNotifier<int> at;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..color = Color.from(
        alpha: 1,
        red: at.value % 10 / 10,
        green: 0.4,
        blue: 0.6,
      ),
  );

  @override
  bool shouldRepaint(_Video old) => old.at != at;
}

Widget _page(ValueNotifier<int> video, ScrollController scroll) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: _key,
        child: Stack(
          children: [
            Positioned.fill(
              child: ListView(
                controller: scroll,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _Video(video),
                      child: const SizedBox(height: 120),
                    ),
                  ),
                  for (var i = 0; i < 40; i++)
                    SizedBox(
                      height: 30,
                      child: ColoredBox(
                        color: Color(0xFF000000 | (i * 2654435761) & 0xFFFFFF),
                      ),
                    ),
                ],
              ),
            ),
            for (var i = 0; i < _cards; i++)
              Positioned(
                left: 20,
                top: 20.3 + i * 150.35,
                width: 280,
                height: 80,
                child: const RawGlassLayer(
                  settings: GlassOptics.ios27Regular(),
                  child: RawGlass(
                    shape: LiquidRoundedSuperellipse(radius: 24),
                    child: SizedBox.expand(),
                  ),
                ),
              ),
          ],
        ),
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

  late ValueNotifier<int> video;
  late ScrollController scroll;

  // The page stands before the video begins.
  Future<void> rest(WidgetTester tester) async {
    for (var i = 0; i < PlanPolicy.stepFrames; i++) {
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> show(WidgetTester tester) async {
    useView(tester, _view * 2, pixelRatio: 2);
    video = ValueNotifier(0);
    scroll = ScrollController();
    addTearDown(video.dispose);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_page(video, scroll));
    await rest(tester);
  }

  Future<void> play(WidgetTester tester, int frames) async {
    for (var i = 0; i < frames; i++) {
      video.value++;
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('glass beside a video keeps images of its own', (tester) async {
    await show(tester);
    await play(tester, 1);
    final together = report.reads.where((read) => read.changed).single;
    expect(together.glassCount, _cards, reason: '$report');

    await play(tester, PlanPolicy.stepFrames + 10);
    final live = report.reads.where((read) => read.changed).single;
    expect(live.glassCount, 1, reason: '$report');
    for (final read in report.reads) {
      if (read != live) {
        expect(
          read.source,
          LiquidGlassReadSource.heldImage,
          reason: '$report',
        );
      }
    }
  }, skip: skipProperGlassTests);

  testWidgets('and shares a read with it again as the page moves', (
    tester,
  ) async {
    await show(tester);
    await play(tester, PlanPolicy.stepFrames + 10);
    for (var i = 1; i <= 3; i++) {
      scroll.jumpTo(i * 3);
      await play(tester, 1);
      expect(report.reads.single.glassCount, _cards, reason: '$report');
    }
  }, skip: skipProperGlassTests);

  testWidgets('one change now and then parts nothing', (tester) async {
    await show(tester);
    for (var second = 0; second < 3; second++) {
      await play(tester, 1);
      for (var i = 0; i < 60; i++) {
        tester.binding.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    expect(report.reads.single.glassCount, _cards, reason: '$report');
  }, skip: skipProperGlassTests);

  // NEAR: a read of other glass copies another rect, which rounds its blur
  // apart where hard edges lie under the glass.
  testWidgets('leaving the read steps by nothing that shows', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      physicalSize: _view * 2,
      devicePixelRatio: 2,
    );
    video = ValueNotifier(0);
    scroll = ScrollController();
    addTearDown(video.dispose);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      View(view: view, child: _page(video, scroll)),
      wrapWithView: false,
    );
    await rest(tester);
    await play(tester, 1);
    expect(report.reads.first.glassCount, _cards, reason: '$report');
    final before = await view.bytes(tester);
    await play(tester, PlanPolicy.stepFrames + 10);
    expect(report.reads, hasLength(2), reason: '$report');
    final after = await view.bytes(tester);
    // The cards past the video, from the row of pixels between them on.
    final from = 135 * 2 * (_view.width * 2).toInt() * 4;
    var most = 0;
    var sum = 0;
    for (var i = from; i < before.length; i++) {
      final step = (before[i] - after[i]).abs();
      most = math.max(most, step);
      sum += step;
    }
    expect(most, lessThanOrEqualTo(12));
    expect(sum / (before.length - from), lessThan(0.2));
    await tester.pumpWidget(
      View(view: view, child: const SizedBox()),
      wrapWithView: false,
    );
  }, skip: skipProperGlassTests);
}
