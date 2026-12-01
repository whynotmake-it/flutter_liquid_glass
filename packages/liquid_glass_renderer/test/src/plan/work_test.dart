// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass is
// drawn as on a device, and fake glass otherwise.
@Tags(['composer'])
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:liquid_glass_test/liquid_glass_test.dart';
import 'package:material_ui/material_ui.dart';

import '../shared.dart';

const _row = 44.0;

Widget _button(double left, double top, GlassOptics settings) => Positioned(
  left: left,
  top: top,
  width: 44,
  height: 44,
  child: RawGlassLayer(
    settings: settings,
    child: const RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 22),
      child: SizedBox.expand(),
    ),
  ),
);

// A list scrolling under chrome: five buttons along the bottom over a list
// with [rows] rows, each its own colour.
Widget _screen(ScrollController controller, {int buttons = 5, int rows = 80}) {
  const settings = GlassOptics.ios27Regular();
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(400, 800)),
      child: Stack(
        children: [
          Positioned.fill(
            child: ListView.builder(
              controller: controller,
              itemCount: rows,
              itemExtent: _row,
              itemBuilder: (_, i) => ColoredBox(
                color: Color(0xFF000000 | (i * 2654435761) & 0x7F7F7F),
              ),
            ),
          ),
          for (var i = 0; i < buttons; i++)
            _button(8 + i * 76.0, 700, settings),
        ],
      ),
    ),
  );
}

const _tiles = 12;

// Two buttons far apart over one still card of [_tiles] tiles, and under each
// button a mark that [top] or [bottom] moves. The lower mark lies over the
// upper button, so each button has a read of its own.
Widget _overCard(ValueNotifier<double> top, ValueNotifier<double> bottom) {
  const settings = GlassOptics.ios27Regular();
  Widget mark(ValueNotifier<double> left, double y) => ValueListenableBuilder(
    valueListenable: left,
    builder: (_, left, _) => Positioned(
      left: left,
      top: y,
      width: 20,
      height: 20,
      child: const RepaintBoundary(
        child: ColoredBox(color: Color(0xFFFFFFFF)),
      ),
    ),
  );
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: Stack(
              children: [
                for (var i = 0; i < _tiles; i++)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: i * 800 / _tiles,
                    height: 800 / _tiles,
                    child: RepaintBoundary(
                      child: ColoredBox(
                        color: Color(0xFF000000 | (i * 2654435761) & 0x7F7F7F),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        mark(top, 60),
        _button(8, 50, settings),
        mark(bottom, 710),
        _button(8, 700, settings),
      ],
    ),
  );
}

// The glass slots of the frame that hold what their glass shows.
int _filledSlots(WidgetTester tester) {
  var filled = 0;
  void visit(Layer layer) {
    if (layer is GlassSlotLayer && layer.firstChild != null) filled++;
    if (layer is! ContainerLayer) return;
    for (
      var child = layer.firstChild;
      child != null;
      child = child.nextSibling
    ) {
      visit(child);
    }
  }

  visit(tester.binding.renderViews.first.debugLayer!);
  return filled;
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);
  group('a frame nothing changed', () {
    testWidgets('makes no filter, picture or image and replays nothing', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800) * 2.625;
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_screen(controller));
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      // The first frame someone listens to plans, to say why, and the read
      // is due its image on the next.
      await expectGlassBudget(tester);
      await expectGlassBudget(tester);
      final report = await expectGlassBudget(
        tester,
        filtersBuilt: 0,
        picturesRecorded: 0,
        imagesDrawn: 0,
      );
      expect(report.planned, isFalse, reason: '$report');
      expect(report.layersReplayed, 0, reason: '$report');
      expect(report.repaintsAsked, 0, reason: '$report');
      expect(report.reads.first.changed, isFalse, reason: '$report');
    }, skip: skipProperGlassTests);
  });

  group('a frame nothing changed in stands on the last plan', () {
    Future<LiquidGlassFrameReport> settled(
      WidgetTester tester,
      ScrollController controller,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_screen(controller));
      for (var i = 0; i < 90; i++) {
        tester.binding.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 16));
      }
      await expectGlassBudget(tester);
      return expectGlassBudget(tester);
    }

    testWidgets('until a read is due its image', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // An image dear enough that a read waits some frames for it: at its
      // measured price a button with a haze, three passes a frame, is due
      // one in the frame after the first that is listened to, which plans.
      debugGlassPolicy = const PlanPolicy(imagePasses: 30);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_screen(controller));
      final reports = <LiquidGlassFrameReport>[];
      for (var i = 0; i < 120; i++) {
        reports.add(await expectGlassBudget(tester));
      }
      final bought = reports.indexWhere((report) => report.imagesDrawn > 0);
      expect(bought, greaterThan(0), reason: reports.last.toString());
      expect(reports[bought].planned, isTrue);
      expect(reports[bought - 1].planned, isFalse);
      expect(reports.last.planned, isFalse);
      expect(reports.last.imageReads, reports.last.reads.length);
    }, skip: skipProperGlassTests);

    testWidgets('but not when the page moved', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await settled(tester, controller);
      controller.jumpTo(30);
      final report = await expectGlassBudget(tester);
      expect(report.planned, isTrue, reason: '$report');
      expect(report.reads.first.changed, isTrue, reason: '$report');
    }, skip: skipProperGlassTests);

    // A paint empties the slot the plan fills; the plan is shown into it
    // again as it was.
    testWidgets('and shows it again when glass painted', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await settled(tester, controller);
      final filled = _filledSlots(tester);
      expect(filled, greaterThan(0));
      for (final glass in find.byType(RawGlassLayer).evaluate()) {
        glass.renderObject!.markNeedsPaint();
      }
      final report = await expectGlassBudget(tester);
      expect(report.planned, isFalse, reason: '$report');
      expect(report.imagesDrawn, 0, reason: '$report');
      expect(_filledSlots(tester), filled);
    }, skip: skipProperGlassTests);

    // A read that changed in the frame its plan was made in holds still in
    // a frame the plan stands on: where its glass did not paint, nothing of
    // it is replayed again.
    testWidgets('and replays no read that held still', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final top = ValueNotifier<double>(10);
      final bottom = ValueNotifier<double>(10);
      addTearDown(top.dispose);
      addTearDown(bottom.dispose);
      await tester.pumpWidget(_overCard(top, bottom));
      for (var i = 0; i < 3; i++) {
        await expectGlassBudget(tester);
      }
      Future<int> replayedOnPaint() async {
        await expectGlassBudget(tester);
        find
            .byType(RawGlassLayer)
            .first
            .evaluate()
            .single
            .renderObject!
            .markNeedsPaint();
        final report = await expectGlassBudget(tester);
        expect(report.planned, isFalse, reason: '$report');
        return report.layersReplayed;
      }

      final still = await replayedOnPaint();
      bottom.value += 10;
      expect(await replayedOnPaint(), still);
    }, skip: skipProperGlassTests);

    testWidgets('but not when the glass went away', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await settled(tester, controller);
      await tester.pumpWidget(_screen(controller, buttons: 4));
      final report = await expectGlassBudget(tester);
      expect(report.reads.first.glassCount, 4, reason: '$report');
    }, skip: skipProperGlassTests);
  });

  group('a scroll frame', () {
    testWidgets('makes no more filters than reads that changed', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_screen(controller));
      for (var i = 0; i < 30; i++) {
        controller.jumpTo(i * 3);
        await tester.pump(const Duration(milliseconds: 16));
      }

      controller.jumpTo(100);
      final report = await expectGlassBudget(tester, backdropReads: 0);
      final changed = report.reads.where((read) => read.changed).length;
      expect(
        report.filtersBuilt,
        lessThanOrEqualTo(changed),
        reason: '$report',
      );
      expect(report.repaintsAsked, 0, reason: '$report');
    }, skip: skipProperGlassTests);

    testWidgets('replays in proportion to what it shows, not to the list', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<int> replayed(int rows) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_screen(controller, rows: rows));
        for (var i = 0; i < 12; i++) {
          controller.jumpTo(i * 3);
          await tester.pump(const Duration(milliseconds: 16));
        }
        controller.jumpTo(60);
        final report = await expectGlassBudget(tester);
        return report.layersReplayed;
      }

      expect(await replayed(2000), lessThanOrEqualTo(await replayed(40) + 2));
    }, skip: skipProperGlassTests);
  });

  // The engine retains the read nothing changed under, with what it kept of
  // the card inside: the other read adds a layer of its own.
  testWidgets('a part of the page two reads keep goes into a scene once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final top = ValueNotifier<double>(0);
    final bottom = ValueNotifier<double>(0);
    addTearDown(top.dispose);
    addTearDown(bottom.dispose);
    await tester.pumpWidget(_overCard(top, bottom));
    top.value = 10;
    bottom.value = 10;
    await expectGlassBudget(tester);

    for (final mark in [bottom, top, bottom]) {
      mark.value += 10;
      final report = await expectGlassBudget(tester, reads: 2, imagesDrawn: 0);
      expect(
        report.reads.where((read) => read.changed),
        hasLength(1),
        reason: '$report',
      );
      expect(report.layersReplayed, lessThan(_tiles), reason: '$report');
    }
  }, skip: skipProperGlassTests);

  testWidgets('a texture under glass stays in a scene read', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(400, 800)),
          child: Stack(
            children: [
              const Positioned.fill(child: Texture(textureId: 1)),
              _button(
                8,
                100,
                const GlassOptics.ios27Regular(),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    final report = await expectGlassBudget(tester, backdropReads: 0);
    expect(report.reads.single.source, LiquidGlassReadSource.scene);
    expect(report.reads.single.changed, isTrue);
  }, skip: skipProperGlassTests);

  group('the report', () {
    testWidgets('says what the frame read and made', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_screen(controller));
      await tester.pump();

      final report = await expectGlassBudget(tester);
      final text = '$report';
      expect(report.reads, isNotEmpty);
      expect(text, contains('reads ${report.reads.length}'));
      expect(text, contains('R0 '));
      expect(report.walkDuration, isNot(Duration.zero));
    }, skip: skipProperGlassTests);

    testWidgets('names a layer type nobody registered', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const settings = GlassOptics.ios27Regular();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: Stack(
              children: [
                const Positioned.fill(child: _Foreign()),
                _button(8, 100, settings),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final report = await expectGlassBudget(tester, backdropReads: 1);
      expect(
        report.notes.join('\n'),
        allOf(
          contains('_ForeignLayer (unregistered)'),
          contains('LiquidGlassUnderlay.registerLayer'),
        ),
      );
    }, skip: skipProperGlassTests);

    testWidgets('stops when nobody listens', (tester) async {
      final seen = <LiquidGlassFrameReport>[];
      void note(LiquidGlassFrameReport report) => seen.add(report);
      LiquidGlassFrameReports.addListener(note);
      LiquidGlassFrameReports.removeListener(note);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_screen(controller));
      await tester.pump();
      expect(seen, isEmpty);
    });

    testWidgets('prints every frame while the switch is on', (tester) async {
      final printed = <String>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
      debugPrintLiquidGlassFrameReports = true;
      try {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_screen(controller));
        await tester.pump();
        expect(printed.where((line) => line.startsWith('view ')), isNotEmpty);
        debugPrintLiquidGlassFrameReports = false;
        printed.clear();
        tester.binding.scheduleFrame();
        await tester.pump();
        expect(printed, isEmpty);
      } finally {
        debugPrintLiquidGlassFrameReports = false;
        debugPrint = print;
      }
    }, skip: skipProperGlassTests);

    testWidgets('shows over the app in an overlay', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        LiquidGlassReportOverlay(child: _screen(controller)),
      );
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('reads '), findsOneWidget);
    }, skip: skipProperGlassTests);
  });
}

class _ForeignLayer extends ContainerLayer {}

class _Foreign extends LeafRenderObjectWidget {
  const _Foreign();

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderForeign();
}

class _RenderForeign extends RenderBox {
  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.pushLayer(_ForeignLayer(), (context, offset) {}, offset);
  }
}
