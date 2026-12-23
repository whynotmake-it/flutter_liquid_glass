// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the glass
// reads copies, which only Impeller draws.
//
// Two buttons at the ends of a bar share a read, and what spins, plays or runs
// between them lies in the copy they share and shows in neither.
@Tags(['composer'])
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const _view = Size(400, 200);
const _between = Rect.fromLTWH(180, 60, 40, 40);

class _Live(final ValueNotifier<int> at) extends CustomPainter {
  this : super(repaint: at);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..color = Color.from(
        alpha: 1,
        red: at.value % 14 / 13,
        green: at.value % 14 / 13,
        blue: 0,
      ),
  );

  @override
  bool shouldRepaint(_Live old) => old.at != at;
}

const _shape = RawGlass(
  shape: LiquidRoundedSuperellipse(radius: 30),
  child: SizedBox.square(dimension: 60),
);

const _chip = RawGlass(
  shape: LiquidRoundedSuperellipse(radius: 14),
  child: SizedBox.square(dimension: 28),
);

Widget _glass(Widget child, {double? refraction}) => RawGlassLayer(
  settings: const GlassOptics.ios27Regular().copyWith(
    refractionAmount: refraction,
  ),
  child: child,
);

Widget _page(
  ValueNotifier<int> live,
  List<Widget> glass, {
  Rect where = _between,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFF4060A0))),
      ),
      Positioned.fromRect(
        rect: where,
        child: RepaintBoundary(child: CustomPaint(painter: _Live(live))),
      ),
      ...glass,
    ],
  ),
);

void main() {
  late LiquidGlassFrameReport report;
  void hear(LiquidGlassFrameReport heard) => report = heard;
  late ValueNotifier<int> live;
  setUp(() {
    debugLiquidGlassReadsCopies = true;
    LiquidGlassFrameReports.addListener(hear);
    live = ValueNotifier(0);
  });
  tearDown(() {
    LiquidGlassFrameReports.removeListener(hear);
    live.dispose();
  });

  Future<void> play(WidgetTester tester, int frames) async {
    for (var i = 0; i < frames; i++) {
      live.value++;
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  void expectHeld(int glass) {
    final read = report.reads.single;
    expect(read.glassCount, glass, reason: '$report');
    expect(read.source, LiquidGlassReadSource.heldImage, reason: '$report');
  }

  Widget at(double left, [Widget? child]) =>
      Positioned(left: left, top: 50, child: child ?? _glass(_shape));

  testWidgets('glass on both sides of what moves is held', (tester) async {
    useView(tester, _view * 2, pixelRatio: 2);
    await tester.pumpWidget(_page(live, [at(10), at(330)]));
    await play(tester, 12);
    for (var i = 0; i < 40; i++) {
      await play(tester, 1);
      expectHeld(2);
    }
  }, skip: skipProperGlassTests);

  testWidgets('and so are the shapes of one layer', (tester) async {
    useView(tester, _view * 2, pixelRatio: 2);
    await tester.pumpWidget(
      _page(live, [
        Positioned(
          left: 10,
          right: 10,
          top: 50,
          child: _glass(
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_shape, _shape],
            ),
          ),
        ),
      ]),
    );
    await play(tester, 12);
    for (var i = 0; i < 40; i++) {
      await play(tester, 1);
      expectHeld(1);
    }
  }, skip: skipProperGlassTests);

  // How far the pixels [tester] shows lie from those of the same page built
  // anew.
  Future<int> offAnew(
    WidgetTester tester,
    CapturingView view,
    Future<void> Function() show,
  ) async {
    final came = await view.bytes(tester);
    await tester.pumpWidget(
      View(view: view, child: const SizedBox()),
      wrapWithView: false,
    );
    await show();
    final anew = await view.bytes(tester);
    var most = 0;
    for (var i = 0; i < anew.length; i++) {
      most = math.max(most, (came[i] - anew[i]).abs());
    }
    return most;
  }

  testWidgets('glass that comes over it shows it as it is now', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      physicalSize: _view * 2,
      devicePixelRatio: 2,
    );
    Future<void> show(double middle) => tester.pumpWidget(
      View(view: view, child: _page(live, [at(10), at(middle), at(330)])),
      wrapWithView: false,
    );

    await show(76);
    await play(tester, 13);
    expectHeld(3);
    await show(170);
    expect(
      await offAnew(tester, view, () => show(170)),
      lessThanOrEqualTo(6),
    );
  }, skip: skipProperGlassTests);

  testWidgets('glass that reads the page shows none of it either', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      physicalSize: _view * 2,
      devicePixelRatio: 2,
    );
    Widget still(Rect at, Color color) => Positioned.fromRect(
      rect: at,
      child: RepaintBoundary(child: ColoredBox(color: color)),
    );
    Future<void> show() => tester.pumpWidget(
      View(
        view: view,
        child: _page(live, [
          Positioned.fill(
            child: RepaintBoundary(
              child: Stack(
                children: [
                  still(_between, const Color(0xFFFFFF00)),
                  still(
                    const Rect.fromLTWH(130, 78, 140, 4),
                    const Color(0xFF204080),
                  ),
                ],
              ),
            ),
          ),
          for (final left in [_between.left - 36, _between.right + 8])
            at(left, _glass(_chip, refraction: 0)),
        ], where: const Rect.fromLTWH(150, 60, 10, 4)),
      ),
      wrapWithView: false,
    );
    await show();
    await play(tester, 2);
    expect(report.reads.single.source, LiquidGlassReadSource.scene);
    expect(await offAnew(tester, view, show), lessThanOrEqualTo(1));
  }, skip: skipProperGlassTests);

  for (final oneLayer in [false, true]) {
    testWidgets('small glass ${oneLayer ? 'of one layer ' : ''}near it shows '
        'none of it', (tester) async {
      final view = CapturingView(
        tester,
        physicalSize: _view * 2,
        devicePixelRatio: 2,
      );
      final gap = _between.inflate(8).width;
      final chips = oneLayer
          ? _glass(
              Row(
                spacing: gap,
                mainAxisSize: MainAxisSize.min,
                children: const [_chip, _chip],
              ),
              refraction: 0,
            )
          : Row(
              spacing: gap,
              mainAxisSize: MainAxisSize.min,
              children: [
                _glass(_chip, refraction: 0),
                _glass(_chip, refraction: 0),
              ],
            );
      Future<void> show() => tester.pumpWidget(
        View(
          view: view,
          child: _page(live, [
            Positioned(left: _between.left - 8 - 28, top: 66, child: chips),
          ]),
        ),
        wrapWithView: false,
      );
      await show();
      for (var i = 0; i < 40; i++) {
        live.value += live.value == 0 ? 13 : 14;
        await tester.pump(const Duration(milliseconds: 16));
      }
      expectHeld(oneLayer ? 1 : 2);
      live.value += 1;
      await tester.pump(const Duration(milliseconds: 16));
      expectHeld(oneLayer ? 1 : 2);
      expect(await offAnew(tester, view, show), lessThanOrEqualTo(1));
    }, skip: skipProperGlassTests);
  }
}
