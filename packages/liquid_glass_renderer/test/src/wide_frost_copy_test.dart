// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the copies
// are drawn as Impeller draws them.
@Tags(['composer'])
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('screen');
// On whole device pixels at 2.625x and 3x, so no edge falls between pixels.
const _box = Rect.fromLTWH(56 / 2.625, 200, 224, 80);

// A frost of 7 over rows of text: on a 2.625x or 3x screen it spans more
// than 3.5 pixels of a quarter-size copy, so its copy is an eighth.
Widget _scene(double top) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF101018))),
        Positioned(
          left: 0,
          right: 0,
          top: top,
          child: RepaintBoundary(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var row = 0; row < 30; row++)
                  Text(
                    'Revenue 1234 WWW iii',
                    style: TextStyle(
                      fontSize: 15,
                      color: row.isEven
                          ? const Color(0xFFFFFFFF)
                          : const Color(0xFFE0A030),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned.fromRect(
          rect: _box,
          child: const LiquidGlassBackdropFilter(
            effect: LiquidGlassFilterEffect.frost(sigma: 7),
            child: SizedBox.expand(),
          ),
        ),
      ],
    ),
  ),
);

LiquidGlassBackdropFilterLayer _layer(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

// The green channel inside the frost, at the screen's pixels.
Future<List<int>> _underFrost(WidgetTester tester, double dpr) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_key),
  );
  final image = (await tester.runAsync(
    () => boundary.toImage(pixelRatio: dpr),
  ))!;
  final bytes = (await tester.runAsync(image.toByteData))!.buffer.asUint8List();
  final width = image.width;
  image.dispose();
  final inner = _box.deflate(20);
  return [
    for (
      var y = (inner.top * dpr).round();
      y < (inner.bottom * dpr).round();
      y++
    )
      for (
        var x = (inner.left * dpr).round();
        x < (inner.right * dpr).round();
        x++
      )
        bytes[(y * width + x) * 4 + 1],
  ];
}

// The pixels of [bytes], a capture at [dpr], 14 points inside the frost.
List<int> _inside(List<int> bytes, double dpr) {
  final width = (260 * dpr).round();
  final inner = _box.deflate(14);
  return [
    for (
      var y = (inner.top * dpr).round();
      y < (inner.bottom * dpr).round();
      y++
    )
      ...bytes.sublist(
        (y * width + (inner.left * dpr).round()) * 4,
        (y * width + (inner.right * dpr).round()) * 4,
      ),
  ];
}

void main() =>
    runWideFrostCopyTests(TestWidgetsFlutterBinding.ensureInitialized());

// Copies and the plan's policy as a test found them, back after it.
void _restoreAfter() {
  final copies = debugLiquidGlassReadsCopies;
  final policy = debugGlassPolicy;
  addTearDown(() {
    debugLiquidGlassReadsCopies = copies;
    debugGlassPolicy = policy;
  });
}

/// Shared host/device workload. flutter_tester draws a backdrop filter only
/// in its first render, so the host compares the copy with an image
/// Impeller frosts; a device compares it with the backdrop read too.
void runWideFrostCopyTests(TestWidgetsFlutterBinding binding) {
  final onDevice = binding is LiveTestWidgetsFlutterBinding;

  testWidgets('a frost too wide for a quarter-size copy, drawn over an '
      'eighth-size one, stays near the frost Impeller draws', (tester) async {
    _restoreAfter();
    const dpr = 2.625;
    tester.view
      ..physicalSize = const Size(260, 360) * dpr
      ..devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    await tester.runAsync(precacheLiquidGlass);
    Future<List<int>> capture(PlanPolicy policy, {bool copies = true}) async {
      debugLiquidGlassReadsCopies = copies;
      debugGlassPolicy = policy;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_scene(-90));
      await tester.pumpWidget(_scene(-100));
      return boundaryPixels(tester, find.byKey(_key), pixelRatio: dpr);
    }

    // The reference reads an image Impeller frosts, which lies within a
    // level of reading the backdrop.
    final reference = await capture(const PlanPolicy(shaderBlurs: false));
    expect(_layer(tester).debugImageCopy, isNotNull);
    await capture(const PlanPolicy(maxFrostShare: 4));
    expect(
      _layer(tester).debugImageCopy,
      isNotNull,
      reason: 'too wide for a quarter-size copy',
    );
    final copied = await capture(const PlanPolicy());
    expect(_layer(tester).serves, isTrue);
    expect(
      _layer(tester).debugImageCopy,
      isNull,
      reason: 'frosted in the frame',
    );
    // NEAR: the shader frost over text, as narrower frosts draw it over
    // their half- and quarter-size copies (sigma 3 and 5 here: 51 and 31,
    // on a Mac). On Metal it lay 30 from both the image and the backdrop
    // read.
    final references = {
      'image': reference,
      if (onDevice)
        'backdrop read': await capture(const PlanPolicy(), copies: false),
    };
    for (final MapEntry(key: name, value: pixels) in references.entries) {
      final overall = largestDifference(pixels, copied);
      final inside = largestDifference(
        _inside(pixels, dpr),
        _inside(copied, dpr),
      );
      debugPrint(
        'wide frost: copy against the $name, most $overall, '
        'inside $inside levels',
      );
      expect(overall, lessThanOrEqualTo(37), reason: name);
      expect(inside, lessThanOrEqualTo(31), reason: name);
    }
  }, skip: skipProperGlassTests);

  testWidgets('text under a frost drawn from an eighth-size copy moves with '
      'every pixel of the screen', (tester) async {
    _restoreAfter();
    debugLiquidGlassReadsCopies = true;
    debugGlassPolicy = const PlanPolicy();
    const dpr = 3.0;
    tester.view
      ..physicalSize = const Size(260, 360) * dpr
      ..devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    final steps = <double>[];
    List<int>? last;
    for (var i = 0; i <= 12; i++) {
      await tester.pumpWidget(_scene(-100 + i / dpr));
      await tester.pump();
      expect(_layer(tester).debugImageCopy, isNull);
      final pixels = await _underFrost(tester, dpr);
      if (last != null) {
        var change = 0;
        for (var j = 0; j < pixels.length; j++) {
          change += (pixels[j] - last[j]).abs();
        }
        steps.add(change / pixels.length);
      }
      last = pixels;
    }
    final mean = steps.reduce((a, b) => a + b) / steps.length;
    debugPrint('wide frost: steps under the frost $steps');
    expect(steps.every((step) => step > mean / 2), isTrue, reason: '$steps');
  }, skip: skipProperGlassTests);
}
