// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass is
// drawn as on a device, and fake glass otherwise.
@Tags(['composer'])
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_test/liquid_glass_test.dart';
import 'package:material_ui/material_ui.dart';

import 'plan/scroll_under_chrome.dart';
import 'shared.dart';

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  group('the report', () {
    testWidgets('says what the frame read and made', (tester) async {
      useView(tester, const Size(400, 800));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(scrollUnderChrome(controller));
      await tester.pump();

      final report = await expectGlassBudget(tester);
      final text = '$report';
      expect(report.reads, isNotEmpty);
      expect(text, contains('reads ${report.reads.length}'));
      expect(text, contains('R0 '));
      expect(report.walkDuration, isNot(Duration.zero));
    }, skip: skipProperGlassTests);

    testWidgets('counts what glass draws in a frame that keeps its layers', (
      tester,
    ) async {
      useView(tester, const Size(400, 800));
      final reports = <LiquidGlassFrameReport>[];
      LiquidGlassFrameReports.addListener(reports.add);
      addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
      final shade = ValueNotifier(0);
      addTearDown(shade.dispose);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        Stack(
          textDirection: TextDirection.ltr,
          children: [
            scrollUnderChrome(controller, buttons: 1),
            Positioned(
              left: 0,
              top: 0,
              width: 20,
              height: 20,
              child: ValueListenableBuilder(
                valueListenable: shade,
                builder: (_, value, _) =>
                    ColoredBox(color: Color(0xFF000000 | value * 0x4F4F4F)),
              ),
            ),
          ],
        ),
      );
      controller.jumpTo(30);
      await tester.pump();
      final scrolled = reports.last.work;
      expect(scrolled[LiquidGlassPassKind.glass]?.passes, 1);

      shade.value = 1;
      await tester.pump();
      expect(reports.last.work, scrolled);
    }, skip: skipProperGlassTests);

    testWidgets('counts nothing for glass that has stopped drawing', (
      tester,
    ) async {
      useView(tester, const Size(400, 800));
      final reports = <LiquidGlassFrameReport>[];
      LiquidGlassFrameReports.addListener(reports.add);
      addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      Widget page({required bool shape}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            ListView(
              controller: controller,
              children: [
                for (var i = 0; i < 60; i++)
                  ColoredBox(
                    color: i.isEven
                        ? const Color(0xFF1E88E5)
                        : const Color(0xFFFDD835),
                    child: const SizedBox(height: 40),
                  ),
              ],
            ),
            Positioned(
              left: 20,
              top: 20,
              width: 120,
              height: 50,
              child: LiquidGlassLayer(
                child: shape
                    ? const LiquidGlass(
                        shape: LiquidRoundedSuperellipse(radius: 25),
                        child: SizedBox.expand(),
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ],
        ),
      );
      await tester.pumpWidget(page(shape: true));
      await tester.pump();
      controller.jumpTo(30);
      await tester.pump();
      expect(reports.last.work[LiquidGlassPassKind.glass]?.passes, 1);

      await tester.pumpWidget(page(shape: false));
      controller.jumpTo(60);
      await tester.pump();
      expect(reports.last.work[LiquidGlassPassKind.glass], isNull);

      await tester.pumpWidget(page(shape: true));
      controller.jumpTo(90);
      await tester.pump();
      expect(reports.last.work[LiquidGlassPassKind.glass]?.passes, 1);
    }, skip: skipProperGlassTests);

    testWidgets('says why a read takes the backdrop', (tester) async {
      useView(tester, const Size(400, 800));
      final reports = <LiquidGlassFrameReport>[];
      LiquidGlassFrameReports.addListener(reports.add);
      addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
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
      Widget filtered(LiquidGlassFilterEffect effect) =>
          LiquidGlassBackdropFilter(
            effect: effect,
            child: const SizedBox(width: 200, height: 80),
          );
      Future<LiquidGlassBackdropCause?> causeOf(Widget over) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                ListView(
                  children: [
                    for (var i = 0; i < 30; i++)
                      ColoredBox(
                        color: i.isEven
                            ? const Color(0xFF1E88E5)
                            : const Color(0xFFFDD835),
                        child: const SizedBox(height: 40),
                      ),
                  ],
                ),
                Positioned(left: 40, top: 100, child: over),
              ],
            ),
          ),
        );
        await tester.pump();
        final backdrop = reports.last.reads.where(
          (read) => read.source == LiquidGlassReadSource.backdrop,
        );
        return backdrop.isEmpty ? null : backdrop.single.backdropCause;
      }

      expect(await causeOf(filtered(frost)), isNull);
      expect(
        await causeOf(
          Transform.rotate(angle: 0.2, child: filtered(frost)),
        ),
        LiquidGlassBackdropCause.turned,
      );
      expect(
        await causeOf(
          Transform.scale(scaleX: 1, scaleY: 0.5, child: filtered(frost)),
        ),
        LiquidGlassBackdropCause.scaled,
      );
      expect(
        await causeOf(
          Transform.scale(scaleX: 1, scaleY: 0.9, child: filtered(frost)),
        ),
        isNull,
        reason: 'stretched a little, as a sheet under a finger is',
      );
      expect(
        await causeOf(Opacity(opacity: 0.5, child: filtered(tint))),
        LiquidGlassBackdropCause.fades,
      );
      expect(
        await causeOf(
          Stack(
            children: [
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                child: const SizedBox(width: 200, height: 80),
              ),
              filtered(frost),
            ],
          ),
        ),
        LiquidGlassBackdropCause.undrawableUnder,
      );
      debugLiquidGlassReadsCopies = false;
      expect(
        await causeOf(filtered(frost)),
        LiquidGlassBackdropCause.copiesOff,
      );
    }, skip: skipProperGlassTests);

    testWidgets('names a layer type nobody registered', (tester) async {
      useView(tester, const Size(400, 800));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(400, 800)),
            child: Stack(
              children: [
                const Positioned.fill(child: _Foreign()),
                chromeButton(8, 100),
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
      await tester.pumpWidget(scrollUnderChrome(controller));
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
        await tester.pumpWidget(scrollUnderChrome(controller));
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
      useView(tester, const Size(400, 800));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        LiquidGlassReportOverlay(child: scrollUnderChrome(controller)),
      );
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('reads '), findsOneWidget);
    }, skip: skipProperGlassTests);

    testWidgets('places itself by the directionality above it', (
      tester,
    ) async {
      useView(tester, const Size(400, 800));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: LiquidGlassReportOverlay(
            alignment: AlignmentDirectional.topStart,
            padding: const EdgeInsetsDirectional.only(start: 20),
            child: scrollUnderChrome(controller),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final report = tester.getRect(find.textContaining('reads '));
      expect(report.right, 380);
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
