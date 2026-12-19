// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the copies
// are drawn as Impeller draws them.
@Tags(['composer'])
library;

import 'dart:math';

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

// What the frost lies over: rows of text, whose glyphs Impeller samples
// smoothly, or rows of solid blocks, whose edges land where its samples do.
enum _Rows { text, solid }

Widget _row(int row, _Rows rows) {
  final color = row.isEven ? const Color(0xFFFFFFFF) : const Color(0xFFE0A030);
  return switch (rows) {
    _Rows.text => Text(
      'Revenue 1234 WWW iii',
      style: TextStyle(fontSize: 15, color: color),
    ),
    _Rows.solid => SizedBox(
      height: 18,
      child: Row(
        children: [
          for (var k = 0; k < 12; k++)
            Container(
              width: 9,
              margin: const EdgeInsets.only(right: 7),
              color: (row + k).isEven ? color : const Color(0xFF3050C0),
            ),
        ],
      ),
    ),
  };
}

// A frost over rows, of 7 unless given: on a 2.625x or 3x screen that spans
// more than 3.5 pixels of a quarter-size copy, so its copy is an eighth.
Widget _scene(double top, _Rows rows, {double sigma = 7}) => Directionality(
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
                for (var row = 0; row < 30; row++) _row(row, rows),
              ],
            ),
          ),
        ),
        Positioned.fromRect(
          rect: _box,
          child: LiquidGlassBackdropFilter(
            effect: LiquidGlassFilterEffect.frost(sigma: sigma),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    ),
  ),
);

// Solid rows under a scale of [scale] about the screen's corner, with a
// frost of [sigma] scaled with them, or, [onScreen], a frost [scale] times as
// wide outside the scale, over where the scaled one lies.
Widget _scaledScene(
  double top, {
  required double scale,
  required bool onScreen,
  double sigma = 3,
}) {
  final frost = LiquidGlassBackdropFilter(
    effect: LiquidGlassFilterEffect.frost(
      sigma: onScreen ? sigma * scale : sigma,
    ),
    child: const SizedBox.expand(),
  );
  return Directionality(
    textDirection: TextDirection.ltr,
    child: RepaintBoundary(
      key: _key,
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFF101018))),
          Positioned.fill(
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: top,
                    child: RepaintBoundary(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var row = 0; row < 30; row++)
                            _row(row, _Rows.solid),
                        ],
                      ),
                    ),
                  ),
                  if (!onScreen) Positioned.fromRect(rect: _box, child: frost),
                ],
              ),
            ),
          ),
          if (onScreen)
            Positioned.fromRect(
              rect: Rect.fromLTRB(
                _box.left * scale,
                _box.top * scale,
                _box.right * scale,
                _box.bottom * scale,
              ),
              child: frost,
            ),
        ],
      ),
    ),
  );
}

LiquidGlassBackdropFilterLayer _layer(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

// The green channel inside the frost, at the screen's pixels.
Future<List<int>> _underFrost(WidgetTester tester, double dpr) async {
  final screen = await boundaryImage(
    tester,
    find.byKey(_key),
    pixelRatio: dpr,
  );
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
        screen.rgbaAt(x, y).g,
  ];
}

// The largest difference between [a] and [b] on the rim of [frost] (device
// pixels), the three rows or columns of pixels across each of its edges, and
// off it.
({int rim, int rest}) _rimAndRest(
  List<int> a,
  List<int> b,
  Rect frost,
  double dpr,
) {
  final width = (260 * dpr).round();
  bool across(double edge, int at) => (at - edge.floor()).abs() <= 1;
  var rim = 0;
  var rest = 0;
  for (var i = 0; i < a.length; i++) {
    final pixel = i ~/ 4;
    final x = pixel % width;
    final y = pixel ~/ width;
    final within =
        x >= frost.left - 1 &&
        x < frost.right + 1 &&
        y >= frost.top - 1 &&
        y < frost.bottom + 1;
    final onEdge =
        within &&
        (across(frost.left, x) ||
            across(frost.right, x) ||
            across(frost.top, y) ||
            across(frost.bottom, y));
    final difference = (a[i] - b[i]).abs();
    if (onEdge) {
      rim = max(rim, difference);
    } else {
      rest = max(rest, difference);
    }
  }
  return (rim: rim, rest: rest);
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

  for (final rows in _Rows.values) {
    _frostTests(rows, onDevice: onDevice);
  }

  testWidgets('a frost under a scale of both axes alike is drawn from a copy '
      'as the frost the scale widens, where the scale lays it on the screen', (
    tester,
  ) async {
    _restoreAfter();
    const dpr = 2.625;
    const scale = 0.964;
    useView(tester, const Size(260, 360) * dpr, pixelRatio: dpr);
    await tester.runAsync(precacheLiquidGlass);
    Future<List<int>> capture({
      required bool onScreen,
      bool copies = true,
    }) async {
      debugLiquidGlassReadsCopies = copies;
      debugGlassPolicy = const PlanPolicy();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _scaledScene(-90, scale: scale, onScreen: onScreen),
      );
      await tester.pumpWidget(
        _scaledScene(-100, scale: scale, onScreen: onScreen),
      );
      if (copies) {
        expect(_layer(tester).serves, isTrue, reason: 'onScreen $onScreen');
        expect(_layer(tester).debugImageCopy, isNull);
      }
      return boundaryPixels(tester, find.byKey(_key), pixelRatio: dpr);
    }

    final scaled = await capture(onScreen: false);
    final references = {
      'frost on the screen': await capture(onScreen: true),
      if (onDevice)
        'backdrop read': await capture(onScreen: false, copies: false),
    };
    final frost = Rect.fromLTRB(
      _box.left * scale * dpr,
      _box.top * scale * dpr,
      _box.right * scale * dpr,
      _box.bottom * scale * dpr,
    );
    for (final MapEntry(key: name, value: pixels) in references.entries) {
      final (:rim, :rest) = _rimAndRest(pixels, scaled, frost, dpr);
      final inside = largestDifference(
        _inside(pixels, dpr),
        _inside(scaled, dpr),
      );
      debugPrint(
        'scaled frost: copy against the $name, $rest off the rim, $rim on '
        'it, inside $inside levels',
      );
      final onScreen = name == 'frost on the screen';
      expect(rest, lessThanOrEqualTo(onScreen ? 2 : 26), reason: name);
      expect(inside, lessThanOrEqualTo(onScreen ? 1 : 24), reason: name);
      // NEAR: the frost's bottom edge lies 0.54 of the way into a row of
      // device pixels. The copy weighs that row by how much of it the frost
      // covers, where Impeller's backdrop filter frosts the whole row: on a
      // Mac (Metal) 161 against 106 where the row's sharp side is 224.
      expect(rim, lessThanOrEqualTo(onScreen ? 2 : 64), reason: name);
    }
  }, skip: skipProperGlassTests);

  testWidgets('a frost too wide for an eighth-size copy, drawn over a '
      'sixteenth-size one, stays near the frost Impeller draws', (
    tester,
  ) async {
    _restoreAfter();
    const dpr = 3.0;
    useView(tester, const Size(260, 360) * dpr, pixelRatio: dpr);
    await tester.runAsync(precacheLiquidGlass);
    Future<List<int>> capture(PlanPolicy policy) async {
      debugLiquidGlassReadsCopies = true;
      debugGlassPolicy = policy;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_scene(-90, _Rows.solid, sigma: 15));
      await tester.pumpWidget(_scene(-100, _Rows.solid, sigma: 15));
      return boundaryPixels(tester, find.byKey(_key), pixelRatio: dpr);
    }

    final reference = await capture(const PlanPolicy(shaderBlurs: false));
    final copied = await capture(const PlanPolicy());
    expect(_layer(tester).serves, isTrue);
    expect(
      _layer(tester).debugImageCopy,
      isNull,
      reason: 'frosted in the frame',
    );
    // NEAR: 4 levels on a Mac host.
    final difference = largestDifference(reference, copied);
    debugPrint('wide frost of 15: copy against the image, most $difference');
    expect(difference, lessThanOrEqualTo(10));
  }, skip: skipProperGlassTests);
}

void _frostTests(_Rows rows, {required bool onDevice}) {
  testWidgets('a frost too wide for a quarter-size copy, drawn over an '
      'eighth-size one, stays near the frost Impeller draws (${rows.name} '
      'rows)', (tester) async {
    _restoreAfter();
    const dpr = 2.625;
    useView(tester, const Size(260, 360) * dpr, pixelRatio: dpr);
    await tester.runAsync(precacheLiquidGlass);
    Future<List<int>> capture(PlanPolicy policy, {bool copies = true}) async {
      debugLiquidGlassReadsCopies = copies;
      debugGlassPolicy = policy;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_scene(-90, rows));
      await tester.pumpWidget(_scene(-100, rows));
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
    // NEAR: the shader frost, as narrower frosts draw it over their half-
    // and quarter-size copies (sigma 3 and 5 here: 51 and 31 over text, on
    // a Mac). Over text the copy lay 20 from the image on a Mac host, 23 on
    // Linux and 20 from both the image and the backdrop read on Metal; drawn
    // straight into the eighth-size copy it lay 37.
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
        'wide frost over ${rows.name} rows: copy against the $name, most '
        '$overall, '
        'inside $inside levels',
      );
      expect(overall, lessThanOrEqualTo(26), reason: name);
      expect(inside, lessThanOrEqualTo(24), reason: name);
    }
  }, skip: skipProperGlassTests);

  testWidgets('${rows.name} rows under a frost drawn from an eighth-size copy '
      'move with every pixel of the screen', (tester) async {
    _restoreAfter();
    debugLiquidGlassReadsCopies = true;
    debugGlassPolicy = const PlanPolicy();
    const dpr = 3.0;
    useView(tester, const Size(260, 360) * dpr, pixelRatio: dpr);
    final steps = <double>[];
    List<int>? last;
    for (var i = 0; i <= 12; i++) {
      await tester.pumpWidget(_scene(-100 + i / dpr, rows));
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
    debugPrint('wide frost over ${rows.name} rows: steps $steps');
    expect(steps.every((step) => step > mean / 2), isTrue, reason: '$steps');
  }, skip: skipProperGlassTests);
}
