// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the glass
// reads copies, which only Impeller draws.
//
// A picture's bounds are those of its repaint boundary, and Flutter draws
// what a badge, a shadow or a transform paints past them. Glass over a copy
// shows it too.
@Tags(['composer'])
library;

import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/composer/liquid_glass_underlay.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shape_frame.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_shape.dart';
import 'package:liquid_glass_renderer/src/rendering/painted_ink.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const _view = Size(320, 320);
const _key = ValueKey('page');
const _black = ColoredBox(color: Color(0xFF000000));

/// A header of [content] whose bounds end 40 points above the glass, or
/// [lower] by as much, in a repaint boundary of its own if [apart].
Widget _page(Widget content, {required bool apart, double lower = 0}) {
  final header = SizedBox(height: 200, child: content);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: RepaintBoundary(
      key: _key,
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: ColoredBox(color: Color(0xFFFFFFFF)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: lower - 180,
            child: apart ? RepaintBoundary(child: header) : header,
          ),
          const Positioned(
            left: 20,
            right: 20,
            top: 60,
            height: 60,
            child: RawGlassLayer(
              settings: GlassOptics.ios27Regular(),
              child: RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 30),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Says when it is asked what it holds paints.
class const _Asked(final VoidCallback onAsked)
    extends SingleChildRenderObjectWidget {
  this : super(child: const SizedBox(height: 4, child: _black));

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAsked(onAsked);
}

class _RenderAsked(final VoidCallback onAsked) extends RenderProxyBox {
  @override
  bool paintsChild(RenderBox child) {
    onAsked();
    return super.paintsChild(child);
  }
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  Future<Uint8List> drawn(WidgetTester tester) =>
      boundaryPixels(tester, find.byKey(_key), pixelRatio: 2);

  final contents = <String, Widget>{
    'a badge hung over the edge': const Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 100,
          bottom: -60,
          width: 80,
          height: 90,
          child: _black,
        ),
      ],
    ),
    'a card scaled up': Transform.scale(
      scale: 1.6,
      child: const Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(width: 80, height: 40, child: _black),
      ),
    ),
    'a wide shadow': const Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(blurRadius: 60, spreadRadius: 50)],
        ),
        child: SizedBox(width: 160, height: 40),
      ),
    ),
    'a faded badge': const Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 100,
          bottom: -60,
          width: 80,
          height: 90,
          child: Opacity(opacity: 0.5, child: _black),
        ),
      ],
    ),
  };
  for (final MapEntry(key: name, value: content) in contents.entries) {
    testWidgets('$name shows in the glass', (tester) async {
      useView(tester, _view * 2, pixelRatio: 2);
      await tester.pumpWidget(_page(content, apart: false));
      await tester.pump();
      final whole = await drawn(tester);
      await tester.pumpWidget(_page(content, apart: true));
      await tester.pump();
      expect(
        largestDifference(await drawn(tester), whole),
        lessThanOrEqualTo(heldImageDrift),
      );
    }, skip: skipProperGlassTests);
  }

  group('in the frames of a view', () {
    late CapturingView view;

    Future<void> show(WidgetTester tester, Widget page) =>
        tester.pumpWidget(View(view: view, child: page), wrapWithView: false);

    // The frame of [page] over the one before, and that of [whole] on its own.
    Future<int> difference(
      WidgetTester tester,
      Widget page,
      Widget whole,
    ) async {
      await show(tester, page);
      final moved = await view.bytes(tester);
      await show(tester, const SizedBox());
      await show(tester, whole);
      await tester.pump();
      final alone = await view.bytes(tester);
      await show(tester, const SizedBox());
      return largestDifference(moved, alone);
    }

    testWidgets('it moves in glass that held an image of it', (tester) async {
      view = CapturingView(
        tester,
        physicalSize: _view * 2,
        devicePixelRatio: 2,
      );
      final content = contents.values.first;
      await show(tester, _page(content, apart: true));
      for (var i = 0; i < 40; i++) {
        tester.binding.scheduleFrame();
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(
        await difference(
          tester,
          _page(content, apart: true, lower: -5),
          _page(content, apart: false, lower: -5),
        ),
        lessThanOrEqualTo(heldImageDrift),
      );
    }, skip: skipProperGlassTests);

    testWidgets('a page that held the screen shows it once it moves', (
      tester,
    ) async {
      view = CapturingView(
        tester,
        physicalSize: _view * 2,
        devicePixelRatio: 2,
      );
      Widget slid(double lower, {required bool apart}) {
        const page = Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 100,
              bottom: -60,
              width: 80,
              height: 90,
              child: _black,
            ),
          ],
        );
        return _page(
          OverflowBox(
            alignment: Alignment.bottomCenter,
            maxHeight: 1000,
            child: SizedBox(
              height: 1000,
              child: apart ? const RepaintBoundary(child: page) : page,
            ),
          ),
          apart: false,
          lower: lower,
        );
      }

      await show(tester, slid(400, apart: true));
      await tester.pump();
      expect(
        await difference(
          tester,
          slid(0, apart: true),
          slid(0, apart: false),
        ),
        lessThanOrEqualTo(heldImageDrift),
      );
    }, skip: skipProperGlassTests);
  });

  group('a boundary paints past its bounds', () {
    Future<Rect?> past(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: _key,
              child: SizedBox(width: 100, height: 50, child: child),
            ),
          ),
        ),
      );
      return paintedPast(
        tester.renderObject<RenderRepaintBoundary>(find.byKey(_key)),
        ownPaintOf,
      );
    }

    const hung = Positioned(
      left: 90,
      top: 40,
      width: 30,
      height: 30,
      child: _black,
    );

    testWidgets('where a child hangs out', (tester) async {
      expect(
        await past(
          tester,
          const Stack(clipBehavior: Clip.none, children: [hung]),
        ),
        const Rect.fromLTRB(0, 0, 120, 70),
      );
    });

    testWidgets('not where a clip cuts it off', (tester) async {
      expect(
        await past(tester, const Stack(children: [hung])),
        isNull,
      );
      expect(
        await past(
          tester,
          const ClipRect(
            child: Stack(clipBehavior: Clip.none, children: [hung]),
          ),
        ),
        isNull,
      );
    });

    testWidgets('where a border is drawn outside its box', (tester) async {
      expect(
        await past(
          tester,
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                width: 6,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            ),
          ),
        ),
        const Rect.fromLTRB(-6, -6, 106, 56),
      );
    });

    testWidgets('and asks nothing a clip keeps inside them', (tester) async {
      final asked = <int>[];
      expect(
        await past(
          tester,
          ClipRect(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 5; i++) _Asked(() => asked.add(i)),
              ],
            ),
          ),
        ),
        isNull,
      );
      expect(asked, isEmpty);
      await past(tester, _Asked(() => asked.add(0)));
      expect(asked, isNotEmpty);
    });

    testWidgets('not where the child is hidden or a boundary of its own', (
      tester,
    ) async {
      expect(
        await past(
          tester,
          const Offstage(
            child: Stack(clipBehavior: Clip.none, children: [hung]),
          ),
        ),
        isNull,
      );
      expect(
        await past(
          tester,
          const RepaintBoundary(
            child: Stack(clipBehavior: Clip.none, children: [hung]),
          ),
        ),
        isNull,
      );
    });

    testWidgets('not where glass is laid out larger than it is drawn', (
      tester,
    ) async {
      const drawn = Rect.fromLTWH(60, 10, 30, 30);
      final frame = ValueNotifier(
        const LiquidGlassShapeFrame(
          rect: drawn,
          shape: LiquidRoundedSuperellipse(radius: 10),
        ),
      );
      addTearDown(frame.dispose);
      await past(
        tester,
        RawGlassLayer(
          settings: const GlassOptics.ios27Regular(),
          child: RawGlass.live(frame: frame, child: const SizedBox.expand()),
        ),
      );
      final layer = find.descendant(
        of: find.byType(RawGlassLayer),
        matching: find.byType(RepaintBoundary),
      );
      expect(
        paintedPast(
          tester.renderObject<RenderRepaintBoundary>(layer.first),
          ownPaintOf,
        ),
        isNull,
      );
    });

    testWidgets('not where rows wait past the edge of a list', (tester) async {
      expect(
        await past(
          tester,
          ListView(
            children: [
              for (var i = 0; i < 20; i++)
                const SizedBox(height: 20, child: _black),
            ],
          ),
        ),
        isNull,
      );
    });
  });
}
