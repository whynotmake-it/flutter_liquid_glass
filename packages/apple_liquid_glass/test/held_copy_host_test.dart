@Tags(['macos_pixels'])
library;

// Run with `flutter test --enable-impeller --enable-flutter-gpu`: without
// Impeller there is no glass to read.
//
// A read keeps what did not change in the rows it reads between frames, and
// shows what a fresh mount at the same place shows.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'support/capturing_view.dart';
import 'support/glass_reads.dart';

const _viewSize = Size(300, 600);
const _dpr = 2.0;

Widget _card(Color color) => SizedBox(
  height: 60,
  child: ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Opacity(
      opacity: 0.8,
      child: ColoredBox(color: color),
    ),
  ),
);

Widget _row(int index, ValueListenable<Color> first) => RepaintBoundary(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ValueListenableBuilder(
        valueListenable: first,
        // A boundary of its own: the row around it paints nothing new.
        builder: (_, color, _) => RepaintBoundary(
          child: _card(index.isEven ? color : const Color(0xFF0000C0)),
        ),
      ),
      RepaintBoundary(
        child: _card(
          index.isEven ? const Color(0xFFC00000) : const Color(0xFF00C0C0),
        ),
      ),
    ],
  ),
);

Widget _page(
  CapturingView view,
  ScrollController controller,
  ValueListenable<Color> first,
) => View(
  view: view,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        ListView.builder(
          controller: controller,
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: 40,
          itemBuilder: (_, index) => _row(index, first),
        ),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: 10.0 + 70 * i,
            width: 60,
            top: 10,
            height: 80,
            child: LiquidGlassLayer(
              settings: LiquidGlassSettings.custom(
                colorModel: const LiquidGlassColorModel.ios27Regular(),
                refractionAmount: 60 + i / 100,
              ),
              child: const LiquidGlass(
                shape: LiquidRoundedSuperellipse(radius: 20),
                child: SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  ),
);

Future<void> _expectSameAsFresh(
  WidgetTester tester,
  CapturingView view,
  RgbaPixels moved,
  double offset,
  ValueListenable<Color> first,
) async {
  await view.empty();
  final fresh = ScrollController(initialScrollOffset: offset);
  addTearDown(fresh.dispose);
  await tester.pumpWidget(_page(view, fresh, first), wrapWithView: false);
  await loadGlass(tester);
  await pacedFrame(tester);
  await pacedFrame(tester);
  final direct = await view.pixels();
  var off = 0;
  final (was, now) = (moved.bytes, direct.bytes);
  for (var i = 0; i < was.length; i += 4) {
    if ((was[i] - now[i]).abs() > 3 ||
        (was[i + 1] - now[i + 1]).abs() > 3 ||
        (was[i + 2] - now[i + 2]).abs() > 3) {
      off++;
    }
  }
  expect(off, 0);
}

void main() {
  setUp(() {
    debugLiquidGlassReadsCopies = true;
    // Every read stays in the scene while the test counts what it adds: the
    // rows under each are layers drawn apart, six targets a read.
    debugGlassPolicy = const PlanPolicy(maxPasses: 64);
  });

  testWidgets('a scrolled read adds fewer layers once they hold', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final first = ValueNotifier(const Color(0xFF00C000));
    addTearDown(first.dispose);
    await tester.pumpWidget(
      _page(view, controller, first),
      wrapWithView: false,
    );
    await loadGlass(tester);
    await pacedFrame(tester);

    final reads = GlassReadsProbe();
    final replayed = <int>[];
    var offset = 0.0;
    for (var i = 0; i < 12; i++) {
      offset += 5;
      controller.jumpTo(offset);
      await pacedFrame(tester);
      replayed.add(reads.last.layersReplayed);
    }
    expect(
      reads.last.reads.map((read) => read.source),
      everyElement(LiquidGlassReadSource.scene),
    );
    // Rows that stay under the glass add their pictures once. Bands that
    // overlap walk what an earlier one took this frame, down to what is still
    // free.
    expect(replayed.first, greaterThanOrEqualTo(8));
    expect(replayed.last, lessThanOrEqualTo(replayed.first ~/ 2));
    final moved = await view.pixels();
    await _expectSameAsFresh(tester, view, moved, offset, first);
  }, skip: skipWithoutCopies);

  testWidgets('a held row shows what changed in it', (tester) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final first = ValueNotifier(const Color(0xFF00C000));
    addTearDown(first.dispose);
    await tester.pumpWidget(
      _page(view, controller, first),
      wrapWithView: false,
    );
    await loadGlass(tester);
    await pacedFrame(tester);
    var offset = 0.0;
    for (var i = 0; i < 6; i++) {
      offset += 5;
      controller.jumpTo(offset);
      await pacedFrame(tester);
    }
    first.value = const Color(0xFFC0C000);
    offset += 5;
    controller.jumpTo(offset);
    await pacedFrame(tester);
    final moved = await view.pixels();
    await _expectSameAsFresh(tester, view, moved, offset, first);
  }, skip: skipWithoutCopies);

  testWidgets('a held row brings what the viewport cut when it was kept', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final controller = ScrollController(initialScrollOffset: 110);
    addTearDown(controller.dispose);
    final first = ValueNotifier(const Color(0xFF00C000));
    addTearDown(first.dispose);
    await tester.pumpWidget(
      _page(view, controller, first),
      wrapWithView: false,
    );
    await loadGlass(tester);
    await pacedFrame(tester);
    // The first row's first card lies above the screen, then comes back.
    var offset = 110.0;
    for (var i = 0; i < 20; i++) {
      offset -= 5;
      controller.jumpTo(offset);
      await pacedFrame(tester);
    }
    final moved = await view.pixels();
    await _expectSameAsFresh(tester, view, moved, offset, first);
  }, skip: skipWithoutCopies);
}
