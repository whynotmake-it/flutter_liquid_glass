import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'support/capturing_view.dart';

const _renderers = [
  FlatGlassRenderer(),
  LiquidGlassRenderer(),
  FakeGlassRenderer(),
];

Widget _app(GlassRenderer renderer, Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: GlassScope(
    renderer: renderer,
    child: Align(alignment: Alignment.topLeft, child: child),
  ),
);

Path _kite(Size size) => Path()
  ..moveTo(size.width / 2, 0)
  ..lineTo(size.width, size.height / 2)
  ..lineTo(size.width / 2, size.height)
  ..lineTo(0, size.height / 2)
  ..close();

// Stands in the top of its box, its curve's control point left of the box.
Path _sail(Size size) => Path()
  ..moveTo(size.width * 0.8, 0)
  ..lineTo(size.width * 0.8, size.height * 0.6)
  ..lineTo(size.width * 0.2, size.height * 0.6)
  ..quadraticBezierTo(-size.width * 0.2, 0, size.width * 0.8, 0)
  ..close();

LiquidGlassField? _field(WidgetTester tester) => tester
    .widget<LiquidGlassLayer>(find.byType(LiquidGlassLayer))
    .frame!
    .value
    .field;

Rect _clip(WidgetTester tester) =>
    tester.layers.whereType<ClipPathLayer>().single.clipPath!.getBounds();

void main() {
  test('a path border draws its path in any box, and equals one of the same '
      'function', () {
    const border = GlassPathBorder(_kite);
    final path = border.getOuterPath(const Rect.fromLTWH(10, 20, 100, 60));
    expect(path.getBounds(), const Rect.fromLTWH(10, 20, 100, 60));
    expect(path.contains(const Offset(60, 50)), isTrue);
    expect(path.contains(const Offset(14, 24)), isFalse);
    expect(border, const GlassPathBorder(_kite));
    expect(border, isNot(GlassPathBorder((size) => _kite(size * 1))));
  });

  for (final renderer in _renderers) {
    testWidgets('a surface draws its outline in the first frame it is laid '
        'out in, on $renderer', (tester) async {
      final view = CapturingView(
        tester,
        logicalSize: const Size(120, 120),
        pixelRatio: 1,
      );
      Widget app(Widget child) => View(
        view: view,
        child: _app(
          renderer,
          SizedBox.expand(
            child: ColoredBox(
              color: const Color(0xFF2040C0),
              child: Align(alignment: Alignment.topLeft, child: child),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        app(
          const GlassSurface(child: SizedBox(width: 100, height: 100)),
        ),
        wrapWithView: false,
      );
      await loadGlass(tester);
      await pacedFrame(tester);
      await tester.pumpWidget(app(const SizedBox()), wrapWithView: false);
      await tester.pumpWidget(
        app(
          const GlassSurface(
            outline: GlassPathBorder(_kite),
            child: SizedBox(
              width: 100,
              height: 100,
              child: Align(
                alignment: Alignment.topCenter,
                child: ColoredBox(
                  color: Color(0xFFFF0000),
                  child: SizedBox(width: 100, height: 40),
                ),
              ),
            ),
          ),
        ),
        wrapWithView: false,
      );
      final pixels = await view.pixels();
      bool red(Offset at) {
        final (:r, :g, :b, a: _) = pixels.at(at);
        return r > 200 && g < 60 && b < 60;
      }

      int offPage(Offset at) {
        final (:r, :g, :b, a: _) = pixels.at(at);
        return (r - 0x20).abs() + (g - 0x40).abs() + (b - 0xC0).abs();
      }

      expect(red(const Offset(50, 20)), isTrue, reason: 'content inside');
      expect(red(const Offset(8, 8)), isFalse, reason: 'content outside');
      expect(
        offPage(const Offset(50, 70)),
        greaterThan(60),
        reason: 'glass inside the outline',
      );
      expect(
        offPage(const Offset(6, 94)),
        lessThan(20),
        reason: 'no glass in the corner of the box',
      );
    });
  }

  for (final renderer in _renderers) {
    testWidgets('content stands where it was laid out under an outline off '
        'the middle of its box, on $renderer', (tester) async {
      final view = CapturingView(
        tester,
        logicalSize: const Size(140, 140),
        pixelRatio: 1,
      );
      const content = Key('content');
      await tester.pumpWidget(
        View(
          view: view,
          child: _app(
            renderer,
            const Padding(
              padding: EdgeInsets.all(20),
              child: GlassSurface(
                outline: GlassPathBorder(_sail),
                child: SizedBox.square(
                  key: content,
                  dimension: 100,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ColoredBox(
                      color: Color(0xFFFF0000),
                      child: SizedBox(width: 100, height: 60),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        wrapWithView: false,
      );
      await loadGlass(tester);
      await pacedFrame(tester);
      expect(
        tester.getRect(find.byKey(content)),
        rectMoreOrLessEquals(const Rect.fromLTWH(20, 20, 100, 100)),
      );
      final pixels = await view.pixels();
      bool red(double x, double y) {
        final (:r, :g, :b, a: _) = pixels.at(Offset(20 + x, 20 + y));
        return r > 200 && g < 60 && b < 60;
      }

      expect(red(50, 43), isTrue, reason: 'under the top of the fill');
      expect(red(50, 37), isFalse, reason: 'over the top of the fill');
      expect(red(77, 50), isTrue, reason: 'inside the right edge');
      expect(red(83, 50), isFalse, reason: 'outside the right edge');
      expect(red(50, 57), isTrue, reason: 'inside the bottom edge');
      expect(red(50, 63), isFalse, reason: 'outside the bottom edge');
    });
  }

  testWidgets('a lone outline is shaded from its field on liquid and fake '
      'glass', (tester) async {
    for (final renderer in _renderers.skip(1)) {
      await tester.pumpWidget(
        _app(
          renderer,
          const GlassSurface(
            outline: StarBorder(points: 5),
            child: SizedBox(width: 120, height: 100),
          ),
        ),
      );
      expect(_field(tester), isNotNull, reason: '$renderer');
      expect(
        _field(tester)!.edge.getBounds(),
        const StarBorder(
          points: 5,
        ).getOuterPath(const Rect.fromLTWH(0, 0, 120, 100)).getBounds(),
        reason: '$renderer',
      );
      expect(find.byType(FlatGlassSurface), findsNothing, reason: '$renderer');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an outline in a group draws flat, from its first frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const LiquidGlassRenderer(),
        const GlassGroup(
          child: GlassSurface(
            outline: GlassPathBorder(_kite),
            child: RepaintBoundary(child: SizedBox(width: 100, height: 80)),
          ),
        ),
      ),
    );
    expect(find.byType(FlatGlassSurface), findsOneWidget);
    expect(_clip(tester), const Rect.fromLTWH(0, 0, 100, 80));
  });

  testWidgets('an outline is measured once for a box and a border', (
    tester,
  ) async {
    final asked = <Size>[];
    Path counted(Size size) {
      asked.add(size);
      return _kite(size);
    }

    Widget app(double width, ShapeBorder border) => _app(
      const LiquidGlassRenderer(),
      GlassSurface(
        outline: border,
        child: SizedBox(width: width, height: 60),
      ),
    );
    await tester.pumpWidget(app(100, GlassPathBorder(counted)));
    final first = _field(tester);
    expect(asked, [const Size(100, 60)]);
    for (var i = 0; i < 3; i++) {
      await tester.pumpWidget(app(100, GlassPathBorder(counted)));
    }
    expect(asked, hasLength(1));
    expect(_field(tester), same(first));

    await tester.pumpWidget(app(140, GlassPathBorder(counted)));
    expect(asked, [const Size(100, 60), const Size(140, 60)]);
    expect(_field(tester)!.edge.getBounds().width, 140);

    await tester.pumpWidget(app(140, const StarBorder()));
    expect(asked, hasLength(2));
    expect(
      _field(tester)!.edge.getBounds(),
      const StarBorder()
          .getOuterPath(const Rect.fromLTWH(0, 0, 140, 60))
          .getBounds(),
    );
  });

  testWidgets('an outline follows the direction of the text', (tester) async {
    const border = BeveledRectangleBorder(
      borderRadius: BorderRadiusDirectional.only(topStart: Radius.circular(40)),
    );
    Widget app(TextDirection direction) => _app(
      const LiquidGlassRenderer(),
      Directionality(
        textDirection: direction,
        child: const GlassSurface(
          outline: border,
          child: SizedBox(width: 100, height: 80),
        ),
      ),
    );
    await tester.pumpWidget(app(TextDirection.ltr));
    expect(_field(tester)!.edge.contains(const Offset(4, 4)), isFalse);
    expect(_field(tester)!.edge.contains(const Offset(96, 4)), isTrue);
    await tester.pumpWidget(app(TextDirection.rtl));
    expect(_field(tester)!.edge.contains(const Offset(4, 4)), isTrue);
    expect(_field(tester)!.edge.contains(const Offset(96, 4)), isFalse);
  });

  testWidgets('an empty box draws no body and one that opens draws it', (
    tester,
  ) async {
    Widget app(double side) => _app(
      const LiquidGlassRenderer(),
      GlassSurface(
        outline: const GlassPathBorder(_kite),
        child: SizedBox(width: side, height: side * 0.7),
      ),
    );
    await tester.pumpWidget(app(0));
    expect(tester.takeException(), isNull);
    expect(_field(tester), isNull);
    for (final side in [0.4, 3.0, 12.0, 90.0]) {
      await tester.pumpWidget(app(side));
      expect(tester.takeException(), isNull, reason: 'a side of $side');
      expect(_field(tester), isNotNull, reason: 'a side of $side');
    }
    await tester.pumpWidget(app(0));
    expect(_field(tester), isNull);
  });

  testWidgets('the content keeps its state as the outline comes and goes', (
    tester,
  ) async {
    Widget app(ShapeBorder? outline) => _app(
      const LiquidGlassRenderer(),
      GlassSurface(outline: outline, child: const _Kept()),
    );
    await tester.pumpWidget(app(null));
    final state = tester.state(find.byType(_Kept));
    await tester.pumpWidget(app(const GlassPathBorder(_kite)));
    expect(tester.state(find.byType(_Kept)), same(state));
    await tester.pumpWidget(app(null));
    expect(tester.state(find.byType(_Kept)), same(state));
  });
}

class const _Kept() extends StatefulWidget {
  @override
  State<_Kept> createState() => _KeptState();
}

class _KeptState() extends State<_Kept> {
  @override
  Widget build(BuildContext context) => const SizedBox(width: 80, height: 60);
}
