import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion/fixtures/frames.dart';

const _width = 300.0;

Widget _app(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  GlassThemeData theme = const GlassThemeData(),
}) => Directionality(
  textDirection: direction,
  child: GlassTestScope(
    theme: theme,
    child: Center(
      child: SizedBox(width: _width, child: child),
    ),
  ),
);

Finder get _bar => find.descendant(
  of: find.byType(GlassProgressView),
  matching: find.byType(CustomPaint),
);

RRect _capsule(double left, double width, double height) =>
    RRect.fromRectAndRadius(
      Rect.fromLTWH(left, 0, width, height),
      Radius.circular(height / 2),
    );

PaintPattern _fill(double width, {double left = 0, double height = 4}) => paints
  ..rrect(rrect: _capsule(0, _width, height))
  ..rrect(rrect: _capsule(left, width, height));

const _green = Color(0xFF00AA00);
const _blue = Color(0xFF0000AA);
const _red = Color(0xFFAA0000);
const _track = Color(0x40102030);

PaintPattern _colored(Color track, Color fill) => paints
  ..rrect(rrect: _capsule(0, _width, 4), color: track)
  ..rrect(rrect: _capsule(0, 120, 4), color: fill);

void main() {
  testWidgets('a capsule 4 tall on its track, the fill as far as the '
      'progress, never under 8, none at 0', (tester) async {
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.4)));
    expect(tester.getSize(find.byType(GlassProgressView)), const Size(300, 4));
    expect(_bar, _fill(120));
    await tester.pumpWidget(
      _app(const GlassProgressView(value: 0.01, animated: false)),
    );
    expect(_bar, _fill(8));
    await tester.pumpWidget(
      _app(const GlassProgressView(value: 0, animated: false)),
    );
    expect(
      _bar,
      paints
        ..rrect(rrect: _capsule(0, _width, 4))
        ..everything((method, arguments) => method != #drawRRect),
    );
  });

  testWidgets('a label stands 4 above the bar in the body style, the '
      'current value 4 under it in the caption style and secondary color, '
      'both leading', (tester) async {
    await tester.pumpWidget(
      _app(
        const GlassProgressView(
          value: 0.4,
          label: Text('Downloading'),
          currentValueLabel: Text('40 %'),
        ),
      ),
    );
    final bar = tester.getRect(_bar);
    final label = tester.getRect(find.text('Downloading'));
    final value = tester.getRect(find.text('40 %'));
    expect(bar.height, 4);
    expect(bar.top - label.bottom, moreOrLessEquals(4, epsilon: 0.01));
    expect(value.top - bar.bottom, moreOrLessEquals(4, epsilon: 0.01));
    expect([label.left, value.left], [bar.left, bar.left]);
    TextStyle styleOf(String text) => tester
        .widget<RichText>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .text
        .style!;
    expect(styleOf('Downloading').fontSize, 17);
    expect(
      styleOf('Downloading').color!.toARGB32(),
      GlassColors.label.color.toARGB32(),
    );
    expect(styleOf('40 %').fontSize, 12);
    expect(
      styleOf('40 %').color!.toARGB32(),
      GlassColors.secondaryLabel.color.toARGB32(),
    );
  });

  testWidgets('the bar kind is 2.67 tall with no track', (tester) async {
    await tester.pumpWidget(
      _app(
        const GlassProgressView(value: 0.5, kind: GlassProgressViewKind.bar),
      ),
    );
    expect(tester.getSize(find.byType(GlassProgressView)).height, 2.67);
    expect(_bar, paints..rrect(rrect: _capsule(0, 150, 2.67)));
  });

  testWidgets('right to left, the fill grows from the right', (tester) async {
    await tester.pumpWidget(
      _app(
        const GlassProgressView(value: 0.5),
        direction: TextDirection.rtl,
      ),
    );
    expect(_bar, _fill(150, left: 150));
  });

  testWidgets('a change moves a bar a second, linearly; from 0 it takes '
      'at least 0.2 s', (tester) async {
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.2)));
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.3)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_bar, _fill(_width * 0.25));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_bar, _fill(_width * 0.3));

    await tester.pumpWidget(
      _app(const GlassProgressView(value: 0, animated: false)),
    );
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.05)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_bar, _fill(8), reason: 'half way, under the narrowest fill');
    await tester.pump(const Duration(milliseconds: 110));
    expect(_bar, _fill(15));
  });

  testWidgets('changes that overlap add up: a retarget plateaus until the '
      'first change ends (device run, 0.2 to 0.9 then 0.4)', (tester) async {
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.2)));
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.9)));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpWidget(_app(const GlassProgressView(value: 0.4)));
    for (final ms in [100, 200, 140]) {
      await tester.pump(Duration(milliseconds: ms));
      expect(_bar, _fill(_width * 0.45));
    }
    await tester.pump(const Duration(milliseconds: 60));
    expect(_bar, _fill(_width * 0.4));
  });

  testWidgets('screen readers read the label and the percentage', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const GlassProgressView(value: 0.4, semanticLabel: 'Download')),
    );
    expect(
      find.semantics.byPredicate(
        (node) => node.label == 'Download' && node.value == '40%',
      ),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('a value of a total fills that share of the bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const GlassProgressView(value: 30, total: 120)),
    );
    expect(_bar, _fill(75));
  });

  testWidgets('a timer counting down empties the bar over its interval at a '
      'constant speed and fades the fill out at the end', (tester) async {
    double? width;
    PaintPattern fill() => paints
      ..rrect()
      ..something((method, arguments) {
        if (method != #drawRRect) return false;
        width = (arguments[0] as RRect).width;
        return true;
      });
    final now = DateTime.now();
    await tester.pumpWidget(
      _app(
        GlassProgressView.timer(
          start: now.subtract(const Duration(seconds: 1)),
          end: now.add(const Duration(seconds: 1)),
        ),
      ),
    );
    expect(_bar, fill());
    final first = width!;
    expect(first, moreOrLessEquals(150, epsilon: 15));
    await tester.pumpMotionFrames(31);
    expect(_bar, fill());
    expect(first - width!, moreOrLessEquals(300 * 0.496 / 2, epsilon: 2));
    await tester.pumpMotionFrames(40);
    expect(
      _bar,
      paints
        ..rrect(rrect: _capsule(0, _width, 4))
        ..everything((method, arguments) => method != #drawRRect),
    );
  });

  group('a timer of minutes', () {
    Widget timer({GlassProgressViewStyle? style}) {
      final now = DateTime.now();
      return _app(
        GlassProgressView.timer(
          start: now,
          end: now.add(const Duration(minutes: 3)),
          style: style,
        ),
      );
    }

    testWidgets('draws a frame for each third of a point its fill goes', (
      tester,
    ) async {
      await tester.pumpWidget(timer());
      final drawn = await framesDrawn(tester, count: 125);
      expect(drawn, inInclusiveRange(9, 11), reason: '2 s at 5 a second');
    });

    testWidgets('leaves the tree with no error while other glass lays out', (
      tester,
    ) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      final bar = timer();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ValueListenableBuilder(
            valueListenable: shown,
            builder: (context, shown, _) => Column(
              children: [
                if (shown) bar,
                MotionMeasure(
                  onSize: (_, _) {},
                  child: SizedBox(height: shown ? 10 : 20),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      shown.value = false;
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassProgressView), findsNothing);
    });

    testWidgets('steps by its new length once its box grew from nothing', (
      tester,
    ) async {
      final bar = GlobalKey();
      final now = DateTime.now();
      Widget at(double width) => Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: GlassTestScope(
              key: bar,
              child: GlassProgressView.timer(
                start: now,
                end: now.add(const Duration(minutes: 3)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(at(0));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(at(_width));
      final drawn = await framesDrawn(tester, count: 125);
      expect(drawn, greaterThan(8));
    });

    testWidgets('steps finer for a builder, whose fill may go round', (
      tester,
    ) async {
      await tester.pumpWidget(
        timer(
          style: GlassProgressViewStyle(
            builder: (context, details) => ValueListenableBuilder(
              valueListenable: details.fraction,
              builder: (_, _, _) => const SizedBox.square(dimension: 60),
            ),
          ),
        ),
      );
      final drawn = await framesDrawn(tester, count: 125);
      expect(drawn, inInclusiveRange(29, 33));
    });

    testWidgets('draws none in a hidden tab, nor past the edge of the screen', (
      tester,
    ) async {
      final bar = GlobalKey();
      Widget at(double left, {bool shown = true}) => TickerMode(
        enabled: shown,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned(
                left: left,
                width: _width,
                child: GlassTestScope(key: bar, child: timer()),
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(at(0));
      expect(await framesDrawn(tester), isPositive);
      await tester.pumpWidget(at(0, shown: false));
      await tester.pump();
      expect(await framesDrawn(tester), 0);
      await tester.pumpWidget(at(-400));
      await tester.pump();
      expect(await framesDrawn(tester), 0);
    });
  });

  testWidgets('a timer reads its time on the motion clock: a driven clock '
      'moves it, and a new interval starts where that clock stands', (
    tester,
  ) async {
    double? width;
    PaintPattern fill() => paints
      ..rrect()
      ..something((method, arguments) {
        if (method != #drawRRect) return false;
        width = (arguments[0] as RRect).width;
        return true;
      });
    final clock = ManualMotionClock();
    final now = DateTime.now();
    Widget timer(int seconds) => MotionClockScope(
      clock: clock,
      child: _app(
        GlassProgressView.timer(
          start: now,
          end: now.add(Duration(seconds: seconds)),
          countsDown: false,
        ),
      ),
    );
    await tester.pumpWidget(timer(10));
    clock.advanceTo(5);
    await tester.pump();
    expect(_bar, fill());
    expect(width, moreOrLessEquals(150, epsilon: 1));
    await tester.pumpWidget(timer(20));
    expect(_bar, fill());
    expect(width, moreOrLessEquals(75, epsilon: 1));
  });

  testWidgets("a theme's style colors the fill and the track, and the "
      "view's own style wins over it field by field", (tester) async {
    const theme = GlassThemeData(
      styles: [
        GlassProgressViewStyle(progressColor: _green, trackColor: _track),
      ],
    );
    await tester.pumpWidget(
      _app(const GlassProgressView(value: 0.4), theme: theme),
    );
    expect(_bar, _colored(_track, _green));
    await tester.pumpWidget(
      _app(
        const GlassProgressView(
          value: 0.4,
          style: GlassProgressViewStyle(progressColor: _blue),
        ),
        theme: theme,
      ),
    );
    expect(_bar, _colored(_track, _blue));
  });

  testWidgets("a theme's builder gets the bar's details and draws in place "
      'of the default bar; screen readers still read the progress', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    GlassProgressViewDetails? seen;
    final theme = GlassThemeData(
      styles: [
        GlassProgressViewStyle(
          builder: (context, details) {
            seen = details;
            return const SizedBox(height: 10);
          },
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        const GlassProgressView(
          value: 0.4,
          kind: GlassProgressViewKind.bar,
          semanticLabel: 'Download',
        ),
        direction: TextDirection.rtl,
        theme: theme,
      ),
    );
    expect(find.byType(GlassProgressBar), findsNothing);
    expect(
      tester.getSize(find.byType(GlassProgressView)),
      const Size(_width, 10),
    );
    final details = seen!;
    expect(details.kind, GlassProgressViewKind.bar);
    expect(details.direction, TextDirection.rtl);
    expect(details.fraction.value, moreOrLessEquals(0.4));
    expect(details.opacity.value, 1);
    expect(
      find.semantics.byPredicate(
        (node) => node.label == 'Download' && node.value == '40%',
      ),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('a builder that keeps the bar with colors of its own draws '
      'them, and the bar kind keeps no track', (tester) async {
    Widget view(GlassProgressViewKind kind) => _app(
      GlassProgressView(
        value: 0.4,
        kind: kind,
        style: GlassProgressViewStyle(
          builder: (context, details) => GlassProgressBar(
            details: details,
            progressColor: _red,
            trackColor: _track,
          ),
        ),
      ),
    );
    await tester.pumpWidget(view(GlassProgressViewKind.standard));
    expect(_bar, _colored(_track, _red));
    await tester.pumpWidget(view(GlassProgressViewKind.bar));
    expect(
      _bar,
      paints
        ..rrect(rrect: _capsule(0, 120, 2.67), color: _red)
        ..everything((method, arguments) => method != #drawRRect),
    );
  });
}
