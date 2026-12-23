// Glass inside a flying Matched reads what lies under it where the flight
// draws it. Run with `flutter test --enable-impeller --enable-flutter-gpu`:
// without Impeller there is no glass to read.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/matched.dart'
    show RenderMatched;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/glass_reads.dart';

const _glass = Key('glass');
const _from = Offset(20, 20);
const _to = Offset(250, 400);

class const _Swap({required final Widget Function(bool moved) builder})
    extends StatefulWidget {
  @override
  State<_Swap> createState() => _SwapState();
}

class _SwapState() extends State<_Swap> {
  bool moved = false;

  void move() => setState(() => moved = true);

  @override
  Widget build(BuildContext context) => widget.builder(moved);
}

Widget _card(bool moved, Widget Function(Widget glass) wrap) => Matched(
  key: ValueKey(moved),
  id: #card,
  child: SizedBox.square(
    dimension: 80,
    child: wrap(
      GlassSurface(
        key: moved ? _glass : null,
        child: const SizedBox.expand(),
      ),
    ),
  ),
);

Widget _app(Widget Function(Widget glass) wrap, {bool grouped = false}) {
  Widget page(bool moved) => Stack(
    children: [
      const Positioned.fill(child: ColoredBox(color: Color(0xFF204060))),
      for (var i = 0; i < 10; i++)
        Positioned(
          left: 10,
          top: 20.0 + i * 50,
          child: const Text('Under the glass'),
        ),
      Positioned(
        left: (moved ? _to : _from).dx,
        top: (moved ? _to : _from).dy,
        child: _card(moved, wrap),
      ),
    ],
  );
  return Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: _Swap(
        builder: (moved) =>
            grouped ? GlassGroup(child: page(moved)) : page(moved),
      ),
    ),
  );
}

Future<void> _frame(WidgetTester tester) async {
  await tester.pump(glassPumpStep);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
}

void main() {
  setUp(() {
    debugLiquidGlassReadsCopies = true;
  });

  for (final (name, wrap, grouped) in <(String, Widget Function(Widget), bool)>[
    ('alone', (glass) => glass, false),
    (
      'behind a repaint boundary',
      (glass) => RepaintBoundary(child: glass),
      false,
    ),
    ('in a group above the flight', (glass) => glass, true),
  ]) {
    testWidgets('glass in a flying Matched reads where it is drawn: $name', (
      tester,
    ) async {
      await tester.runAsync(precacheGlass);
      glassHostWindow.apply(tester);
      final reads = GlassReadsProbe();

      await tester.pumpWidget(_app(wrap, grouped: grouped));
      for (var i = 0; i < 3; i++) {
        await _frame(tester);
      }
      tester.state<_SwapState>(find.byType(_Swap)).move();
      for (var i = 0; i < 6; i++) {
        await _frame(tester);
      }
      final drawn = tester
          .renderObject<RenderMatched>(
            find.ancestor(
              of: find.byKey(_glass),
              matching: find.byType(Matched),
            ),
          )
          .debugPresented!
          .rect;
      final rest = _to & const Size(80, 80);
      expect(
        (drawn.center - rest.center).distance,
        greaterThan(60),
        reason: 'the flight is still on its way',
      );
      final read = reads.last.reads.single.footprint;
      expect(read.contains(drawn.center), isTrue, reason: '$read, $drawn');
      expect(read.contains(rest.center), isFalse, reason: '$read, $rest');
    }, skip: skipWithoutCopies);
  }
}
