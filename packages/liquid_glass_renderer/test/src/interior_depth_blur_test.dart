// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the copies
// are drawn as Impeller draws them.
@Tags(['composer'])
library;

import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';

import 'shared.dart';

const _key = ValueKey('screen');
const _dpr = 3.0;
const _glass = Rect.fromLTWH(20, 40, 300, 360);

// Squares of [cell] logical pixels: what a blur leaves of them falls with
// its sigma.
class _Checker extends CustomPainter {
  const _Checker(this.cell);

  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final black = Paint()..color = const Color(0xFF000000);
    for (var y = 0; y * cell < size.height; y++) {
      for (var x = y.isEven ? 0 : 1; x * cell < size.width; x += 2) {
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), black);
      }
    }
  }

  @override
  bool shouldRepaint(_Checker oldDelegate) => cell != oldDelegate.cell;
}

Widget _scene(
  LiquidGlassSettings settings, {
  required double cell,
  double slider = 0,
  Rect glass = _glass,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: LiquidGlassTheme.merge(
    sliderPosition: slider,
    child: RepaintBoundary(
      key: _key,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _Checker(cell))),
          Positioned.fromRect(
            rect: glass,
            child: LiquidGlassLayer(
              settings: settings,
              child: const LiquidGlass(
                shape: LiquidRoundedSuperellipse(radius: 40),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

// How much of the checker shows through the glass, by 40 pixel columns
// from its left edge to its middle: the standard deviation of the screen's
// green channel over the glass's middle rows.
Future<List<double>> _contrastFromEdge(WidgetTester tester) async {
  final screen = await boundaryImage(
    tester,
    find.byKey(_key),
    pixelRatio: _dpr,
  );
  final left = (_glass.left * _dpr).round();
  final middle = (_glass.center.dx * _dpr).round();
  final top = ((_glass.top + 120) * _dpr).round();
  final bottom = ((_glass.bottom - 120) * _dpr).round();
  const bin = 40;
  return [
    for (var from = left; from + bin <= middle; from += bin)
      () {
        var sum = 0.0;
        var squares = 0.0;
        for (var y = top; y < bottom; y++) {
          for (var x = from; x < from + bin; x++) {
            final green = screen.rgbaAt(x, y).g.toDouble();
            sum += green;
            squares += green * green;
          }
        }
        final count = bin * (bottom - top);
        final mean = sum / count;
        return sqrt(max(0, squares / count - mean * mean));
      }(),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Regular glass blurs the checker away from a third of the way in, so its
  // squares are 40 pixels; clear glass blurs little, so its are 20.
  for (final (name, settings, slider, cell) in [
    (
      'regular glass, encoded in an atlas',
      const LiquidGlassSettings.ios27Regular(),
      0.0,
      40 / _dpr,
    ),
    (
      'clear glass, worked out in the shader',
      const LiquidGlassSettings.ios27Clear(),
      0.5,
      20 / _dpr,
    ),
  ]) {
    testWidgets('$name blurs more toward its middle, gradually from its '
        'bevel, with no step where its edge stops being read', (
      tester,
    ) async {
      final copies = debugLiquidGlassReadsCopies;
      final policy = debugGlassPolicy;
      addTearDown(() {
        debugLiquidGlassReadsCopies = copies;
        debugGlassPolicy = policy;
      });
      debugLiquidGlassReadsCopies = true;
      debugGlassPolicy = const PlanPolicy();
      useView(tester, const Size(340, 440) * _dpr, pixelRatio: _dpr);
      await tester.pumpWidget(_scene(settings, cell: cell, slider: slider));
      await tester.pump();
      final profile = await _contrastFromEdge(tester);
      debugPrint('$name: ${[for (final s in profile) s.toStringAsFixed(3)]}');
      // The bevel ends 60 pixels in. The geometry reads the edge exactly to
      // about 140 pixels; a blur that jumped there to its middle's would
      // leave nothing of the checker 160 to 200 pixels in.
      expect(profile[4], greaterThan(profile[2] / 2), reason: '$profile');
      expect(profile.last, lessThan(profile[2] * 0.8), reason: '$profile');
    }, skip: skipProperGlassTests);
  }

  testWidgets('glass encodes the depth of its interior only where it blurs '
      'a copy by depth: not without copies, not small glass whose blur is '
      'even, not clear glass that blurs nothing', (tester) async {
    final copies = debugLiquidGlassReadsCopies;
    final policy = debugGlassPolicy;
    addTearDown(() {
      debugLiquidGlassReadsCopies = copies;
      debugGlassPolicy = policy;
    });
    debugGlassPolicy = const PlanPolicy();
    useView(tester, const Size(340, 440) * _dpr, pixelRatio: _dpr);
    Future<bool> interior(
      LiquidGlassSettings settings, {
      bool readsCopies = true,
      Rect glass = _glass,
      double slider = 0,
    }) async {
      debugLiquidGlassReadsCopies = readsCopies;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _scene(settings, cell: 40 / _dpr, glass: glass, slider: slider),
      );
      await tester.pump();
      final interiors = {
        for (final layer
            in tester.allRenderObjects.whereType<RenderLiquidGlassLayer>())
          layer.need.interior,
      };
      expect(interiors, hasLength(1));
      return interiors.single;
    }

    const regular = LiquidGlassSettings.ios27Regular();
    expect(await interior(regular), isTrue);
    expect(await interior(regular, readsCopies: false), isFalse);
    expect(
      await interior(regular, glass: const Rect.fromLTWH(20, 40, 44, 44)),
      isFalse,
    );
    const clear = LiquidGlassSettings.ios27Clear();
    expect(await interior(clear, slider: 0.5), isTrue);
    expect(await interior(clear), isFalse);
  }, skip: skipProperGlassTests);
}
