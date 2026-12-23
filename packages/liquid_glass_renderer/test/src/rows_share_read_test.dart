// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the rows
// read copies, which only Impeller draws.
//
// Rows of a list that each paint something of their own before their glass,
// an avatar or a title. A picture says only that it lies in its repaint
// boundary, the whole row, so what lies under the glass is read off the
// render objects that painted it.
@Tags(['composer'])
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'shared.dart';

const _dpr = 3.0;
const _view = Size(320, 420);
const _key = ValueKey('page');
const _rows = 4;
const _ink = Color(0xFF101018);

Widget _glass({double width = 160, double height = 60}) => LiquidGlassLayer(
  child: LiquidGlass(
    shape: const LiquidRoundedSuperellipse(radius: 20),
    child: SizedBox(width: width, height: height),
  ),
);

Widget _beside(Widget first, {double gap = 12, double height = 60}) => Row(
  children: [
    first,
    SizedBox(width: gap),
    _glass(height: height),
  ],
);

const _avatar = DecoratedBox(
  decoration: BoxDecoration(color: _ink, shape: BoxShape.circle),
  child: SizedBox.square(dimension: 40),
);

class const _Dot() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = _ink);

  @override
  bool shouldRepaint(_Dot oldDelegate) => false;
}

/// Moves its child with no repaint, as a transition on a layer does.
class const _Slide(final ValueNotifier<double> by, {required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSlide(by);
}

class _RenderSlide(final ValueNotifier<double> _by) extends RenderProxyBox {
  final _layer = LayerHandle<TransformLayer>();

  Matrix4 get _transform => Matrix4.translationValues(0, _by.value, 0);

  @override
  bool get alwaysNeedsCompositing => true;

  void _move() => _layer.layer?.transform = _transform;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _by.addListener(_move);
  }

  @override
  void detach() {
    _by.removeListener(_move);
    super.detach();
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  void paint(PaintingContext context, Offset offset) {
    final moving = (_layer.layer ??= TransformLayer())
      ..transform = _transform
      ..offset = offset;
    context.pushLayer(moving, super.paint, Offset.zero);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

/// Paints under all it holds, and says so to no one.
class const _Filled({required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFilled();
}

class _RenderFilled() extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.drawRect(offset & size, Paint()..color = _ink);
    super.paint(context, offset);
  }
}

/// A row of [random] content, most of it beside its glass and some under it.
Widget _madeRow(math.Random random) {
  Widget made(int depth) {
    final child = depth > 0 && random.nextInt(3) > 0 ? made(depth - 1) : null;
    final size = 8.0 + random.nextInt(24);
    final shift = Offset(
      random.nextInt(24) - 12,
      random.nextInt(24) - 12,
    );
    return switch (random.nextInt(9)) {
      0 => Padding(
        padding: EdgeInsets.all(random.nextInt(8).toDouble()),
        child: child ?? _avatar,
      ),
      1 => Transform.translate(offset: shift, child: child ?? _avatar),
      2 => Transform.rotate(angle: random.nextDouble(), child: _avatar),
      3 => Opacity(opacity: 0.4 + random.nextDouble() / 2, child: _avatar),
      4 => ClipRect(child: child ?? _avatar),
      5 => Stack(
        clipBehavior: Clip.none,
        children: [
          child ?? _avatar,
          Positioned(
            left: shift.dx * 2,
            top: shift.dy,
            child: SizedBox.square(
              dimension: size,
              child: const ColoredBox(color: Color(0xFFCC2030)),
            ),
          ),
        ],
      ),
      6 => RepaintBoundary(child: child ?? _avatar),
      7 => Column(
        mainAxisSize: MainAxisSize.min,
        children: [Text('$size'), if (depth > 0) made(0)],
      ),
      _ => FractionalTranslation(
        translation: Offset(shift.dx / 24, 0),
        child: child ?? _avatar,
      ),
    };
  }

  final row = SizedBox(
    height: 60,
    child: OverflowBox(
      alignment: Alignment.topLeft,
      maxWidth: 280,
      maxHeight: 60,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 35.0 + random.nextInt(40),
            top: random.nextInt(10).toDouble(),
            child: made(3),
          ),
          Positioned(left: 110, top: 0, child: _glass()),
        ],
      ),
    ),
  );
  return random.nextBool() ? Transform.scale(scale: 1, child: row) : row;
}

Widget _page(Widget Function(int row) row) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        const Positioned.fill(
          child: RepaintBoundary(child: ColoredBox(color: Color(0xFFE8E8F0))),
        ),
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (var i = 0; i < _rows; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Align(alignment: Alignment.topLeft, child: row(i)),
              ),
          ],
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
  tearDown(() {
    LiquidGlassFrameReports.removeListener(hear);
    debugGlassPolicy = const PlanPolicy();
  });

  Future<void> pump(WidgetTester tester, Widget Function(int row) row) async {
    useView(tester, _view * _dpr, pixelRatio: _dpr);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_page(row));
    await tester.pump();
  }

  final share = <String, Widget Function(int row)>{
    'an avatar': (_) => _beside(_avatar),
    'a title': (i) => _beside(Text('Person $i')),
    'a drawn badge in a boundary of its own': (_) => _beside(
      const RepaintBoundary(
        child: CustomPaint(painter: _Dot(), size: Size.square(40)),
      ),
    ),
    'a switched off label': (_) => Stack(
      children: [
        const Offstage(child: SizedBox(width: 200, child: _avatar)),
        _glass(),
      ],
    ),
    'an avatar in a faded, padded, tapped corner': (_) => _beside(
      Opacity(
        opacity: 0.5,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: GestureDetector(
            onTap: () {},
            child: const ClipRRect(child: _avatar),
          ),
        ),
      ),
    ),
    'an avatar laid out by what room it has, in a box that grows': (_) =>
        LayoutBuilder(
          builder: (context, room) => AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _beside(_avatar),
          ),
        ),
    'a shadow that ends short of it': (_) => _beside(
      const DecoratedBox(
        decoration: BoxDecoration(
          color: _ink,
          boxShadow: [BoxShadow(blurRadius: 4)],
        ),
        child: SizedBox.square(dimension: 40),
      ),
      gap: 20,
    ),
  };
  for (final MapEntry(key: name, value: row) in share.entries) {
    testWidgets('rows whose glass lies beside $name share a read', (
      tester,
    ) async {
      await pump(tester, row);
      expect(report.reads, hasLength(1), reason: report.notes.join('\n'));
    }, skip: !ui.ImageFilter.isShaderFilterSupported);
  }

  final apart = <String, Widget Function(int row)>{
    'a fill': (_) => DecoratedBox(
      decoration: const BoxDecoration(color: _ink),
      child: _glass(),
    ),
    'a fill of a box it is stacked on': (_) => Stack(
      children: [
        const SizedBox(width: 80, height: 60, child: ColoredBox(color: _ink)),
        _glass(),
      ],
    ),
    'a shadow': (_) => _beside(
      const DecoratedBox(
        decoration: BoxDecoration(
          color: _ink,
          boxShadow: [BoxShadow(blurRadius: 16)],
        ),
        child: SizedBox.square(dimension: 40),
      ),
    ),
    'the glow of a title': (_) => _beside(
      const Text(
        'Person',
        style: TextStyle(shadows: [Shadow(blurRadius: 24)]),
      ),
    ),
    'the glow of a word in a title': (_) => _beside(
      const Text.rich(
        TextSpan(
          text: 'Per',
          children: [
            TextSpan(
              text: 'son',
              style: TextStyle(shadows: [Shadow(blurRadius: 24)]),
            ),
          ],
        ),
      ),
    ),
    'a border drawn outside its box': (_) => _beside(
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            width: 16,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
        child: const SizedBox.square(dimension: 40),
      ),
    ),
    'an outline drawn outside its shape': (_) => _beside(
      const DecoratedBox(
        decoration: ShapeDecoration(
          shape: CircleBorder(
            side: BorderSide(
              width: 16,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
        ),
        child: SizedBox.square(dimension: 40),
      ),
    ),
    'an avatar moved under it': (_) => _beside(
      Transform.translate(offset: const Offset(30, 0), child: _avatar),
    ),
    'a title that runs on under it': (_) => _beside(
      const SizedBox(
        width: 30,
        child: Text(
          'A title far wider than its box',
          softWrap: false,
          overflow: TextOverflow.visible,
        ),
      ),
    ),
    'a painter that may draw past its box': (_) => _beside(
      const CustomPaint(painter: _Dot(), size: Size.square(40)),
    ),
    'a fill nobody told of': (_) => _Filled(child: _beside(_avatar)),
    'an avatar near enough to show in its rim': (_) => _beside(
      _avatar,
      gap: 2,
      height: 70,
    ),
  };
  for (final MapEntry(key: name, value: row) in apart.entries) {
    testWidgets('rows whose glass lies over $name read apart', (tester) async {
      await pump(tester, row);
      expect(report.reads, hasLength(_rows), reason: report.notes.join('\n'));
    }, skip: !ui.ImageFilter.isShaderFilterSupported);
  }

  testWidgets('a render object type said to paint nothing holds a row that '
      'shares its read', (tester) async {
    await pump(tester, (_) => _Filled(child: _beside(_avatar)));
    expect(report.reads, hasLength(_rows));
    LiquidGlassUnderlay.registerRenderObjects({_RenderFilled});
    addTearDown(
      () => LiquidGlassUnderlay.unregisterRenderObjects({_RenderFilled}),
    );
    await pump(tester, (_) => _Filled(child: _beside(_avatar)));
    expect(report.reads, hasLength(1));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  // NEAR: glass that shares a read leaves out what lies beside it, which a
  // read of its own shows in its rim.
  for (final (height, most) in [(40.0, 1), (70.0, 7), (100.0, 7), (180.0, 7)]) {
    testWidgets('what glass $height high leaves out by sharing would show in '
        'it by $most levels at most', (tester) async {
      Widget row(double gap, {required bool shown}) => _beside(
        SizedBox(
          width: 40,
          height: height,
          child: shown ? const ColoredBox(color: _ink) : null,
        ),
        gap: gap,
        height: height,
      );
      var gap = 0.0;
      do {
        gap += 0.5;
        await pump(tester, (_) => row(gap, shown: true));
      } while (report.reads.length > 1);
      expect(gap, lessThanOrEqualTo(12));

      debugGlassPolicy = const PlanPolicy(maxShapes: 0);
      Future<List<int>> glass({required bool shown}) async {
        await pump(tester, (_) => row(gap, shown: shown));
        expect(report.reads, hasLength(greaterThan(1)));
        final image = await boundaryImage(
          tester,
          find.byKey(_key),
          pixelRatio: _dpr,
        );
        final box = tester.getRect(find.byType(LiquidGlass).first);
        return [
          for (var y = box.top * _dpr; y < box.bottom * _dpr; y++)
            for (var x = box.left * _dpr; x < box.right * _dpr; x++)
              ...switch (image.rgbaAt(x.round(), y.round())) {
                (:final r, :final g, :final b, a: _) => [r, g, b],
              },
        ];
      }

      expect(
        largestDifference(await glass(shown: true), await glass(shown: false)),
        lessThanOrEqualTo(most),
      );
    }, skip: !ui.ImageFilter.isShaderFilterSupported);
  }

  // The walk over the render objects against what they draw: what it misses
  // under a glass is left out of a shared read, and shows as a hole.
  testWidgets('whatever a row is built of, sharing hides nothing under its '
      'glass', (tester) async {
    var shared = 0;
    for (var seed = 0; seed < 40; seed++) {
      Future<Uint8List> drawn({required bool apart}) async {
        debugGlassPolicy = apart
            ? const PlanPolicy(maxShapes: 0)
            : const PlanPolicy();
        final random = math.Random(seed);
        await pump(tester, (_) => _madeRow(random));
        if (!apart && report.reads.length < _rows) shared++;
        return boundaryPixels(tester, find.byKey(_key), pixelRatio: _dpr);
      }

      expect(
        largestDifference(await drawn(apart: false), await drawn(apart: true)),
        lessThanOrEqualTo(24),
        reason: 'seed $seed',
      );
    }
    expect(shared, greaterThan(20));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('glass on a card that follows another box shows the card in the '
      'frame it comes up', (tester) async {
    final link = LayerLink();
    Widget page({required bool open}) => _page(
      (i) => i > 0
          ? const SizedBox()
          : SizedBox(
              height: 340,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _glass(),
                  Positioned(
                    top: 240,
                    child: CompositedTransformTarget(
                      link: link,
                      child: const SizedBox(width: 1, height: 1),
                    ),
                  ),
                  if (open)
                    CompositedTransformFollower(
                      link: link,
                      child: Row(
                        children: [
                          const RepaintBoundary(child: _avatar),
                          const SizedBox(width: 20),
                          Stack(
                            children: [
                              const SizedBox(
                                width: 160,
                                height: 60,
                                child: ColoredBox(color: _ink),
                              ),
                              _glass(),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
    useView(tester, _view * _dpr, pixelRatio: _dpr);
    await tester.pumpWidget(page(open: false));
    await tester.pump();
    await tester.pumpWidget(page(open: true));
    expect(report.reads, hasLength(2), reason: report.notes.join('\n'));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('what a layer carries under glass without a repaint is seen '
      'where it is', (tester) async {
    LiquidGlassUnderlay.registerRenderObjects({_RenderSlide});
    addTearDown(
      () => LiquidGlassUnderlay.unregisterRenderObjects({_RenderSlide}),
    );
    final by = ValueNotifier<double>(0);
    addTearDown(by.dispose);
    // One boundary holds two rows: the second slides whole.
    await pump(
      tester,
      (i) => i > 0
          ? const SizedBox()
          : SizedBox(
              height: 300,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _beside(_avatar),
                  Positioned(
                    top: 100,
                    left: 0,
                    child: _Slide(by, child: _beside(_avatar)),
                  ),
                ],
              ),
            ),
    );
    expect(report.reads, hasLength(1), reason: report.notes.join('\n'));
    by.value = 60;
    await tester.pump();
    expect(report.reads, hasLength(1), reason: report.notes.join('\n'));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);
}
