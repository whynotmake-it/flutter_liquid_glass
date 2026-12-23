import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paint_probe.dart';

Widget _app(Widget child, {GlassThemeData theme = const GlassThemeData()}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: GlassTestScope(
        theme: theme,
        child: Center(child: child),
      ),
    );

const _green = Color(0xFF00AA00);
const _blue = Color(0xFF0000AA);
const _red = Color(0xFFAA0000);

// The paint of each spoke [finder] draws, in drawing order.
List<Paint> _spokes(Finder finder) {
  final found = <Paint>[];
  expect(
    finder,
    paints..everything((method, arguments) {
      if (method == #drawLine) found.add(arguments[2] as Paint);
      return true;
    }),
  );
  return found;
}

// The colors of the spokes without their brightness, as 0xRRGGBB.
Set<int> _rgb(Finder finder) => {
  for (final paint in _spokes(finder)) paint.color.toARGB32() & 0xFFFFFF,
};

void main() {
  testWidgets('small is 14 across, medium 20 and large 37, read as loading '
      'while it turns', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(const GlassActivityIndicator()));
    expect(
      tester.getSize(find.byType(GlassActivityIndicator)),
      const Size(20, 20),
    );
    expect(find.bySemanticsLabel('Loading...'), findsOneWidget);
    await tester.pumpWidget(
      _app(
        const GlassActivityIndicator(size: GlassActivityIndicatorSize.large),
      ),
    );
    expect(
      tester.getSize(find.byType(GlassActivityIndicator)),
      const Size(37, 37),
    );
    await tester.pumpWidget(
      _app(
        const GlassActivityIndicator(size: GlassActivityIndicatorSize.small),
      ),
    );
    expect(
      tester.getSize(find.byType(GlassActivityIndicator)),
      const Size(14, 14),
    );
    semantics.dispose();
  });

  testWidgets('a label stands centered 6.33 under it in the body style, '
      'the current value 2 under the label in the caption style, both '
      'secondary; they stay while a stopped indicator hides', (tester) async {
    Future<void> pump({required bool animating}) => tester.pumpWidget(
      _app(
        GlassActivityIndicator(
          animating: animating,
          label: const Text('Loading files'),
          currentValueLabel: const Text('3 of 8'),
        ),
      ),
    );
    await pump(animating: true);
    final spinner = tester.getRect(find.byType(GlassActivityIndicatorSpokes));
    final label = tester.getRect(find.text('Loading files'));
    final value = tester.getRect(find.text('3 of 8'));
    expect(spinner.size, const Size(20, 20));
    expect(label.top - spinner.bottom, moreOrLessEquals(6.33, epsilon: 0.01));
    expect(value.top - label.bottom, moreOrLessEquals(2, epsilon: 0.01));
    expect(label.center.dx, moreOrLessEquals(spinner.center.dx));
    expect(value.center.dx, moreOrLessEquals(spinner.center.dx));
    TextStyle styleOf(String text) => tester
        .widget<RichText>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .text
        .style!;
    expect(styleOf('Loading files').fontSize, 17);
    expect(styleOf('3 of 8').fontSize, 12);
    for (final text in ['Loading files', '3 of 8']) {
      expect(
        styleOf(text).color!.toARGB32(),
        GlassColors.secondaryLabel.color.toARGB32(),
      );
    }
    await pump(animating: false);
    expect(find.text('Loading files'), findsOneWidget);
    expect(find.text('3 of 8'), findsOneWidget);
  });

  testWidgets('stopped, it hides in place and is not read; kept, it stays '
      'on its step', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const GlassActivityIndicator(animating: false)),
    );
    expect(
      tester.getSize(find.byType(GlassActivityIndicator)),
      const Size(20, 20),
    );
    expect(find.byType(GlassActivityIndicator), paintsNothing);
    expect(find.bySemanticsLabel('Loading...'), findsNothing);
    await tester.pumpWidget(
      _app(
        const GlassActivityIndicator(animating: false, hidesWhenStopped: false),
      ),
    );
    expect(find.byType(GlassActivityIndicator), paints..line());
    semantics.dispose();
  });

  testWidgets("a theme's style colors the spokes, and the indicator's own "
      'style wins over it', (tester) async {
    const theme = GlassThemeData(
      styles: [GlassActivityIndicatorStyle(color: _green)],
    );
    final indicator = find.byType(GlassActivityIndicator);
    await tester.pumpWidget(_app(const GlassActivityIndicator(), theme: theme));
    expect(_rgb(indicator), {0x00AA00});
    await tester.pumpWidget(
      _app(
        const GlassActivityIndicator(
          style: GlassActivityIndicatorStyle(color: _blue),
        ),
        theme: theme,
      ),
    );
    expect(_rgb(indicator), {0x0000AA});
  });

  testWidgets("a theme's builder gets the spokes' details and draws in "
      'place of the default spokes; screen readers still read it while it '
      'shows', (tester) async {
    final semantics = tester.ensureSemantics();
    final seen = <GlassActivityIndicatorDetails>[];
    final theme = GlassThemeData(
      styles: [
        GlassActivityIndicatorStyle(
          builder: (context, details) {
            seen.add(details);
            return const SizedBox.square(dimension: 30);
          },
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        const GlassActivityIndicator(size: GlassActivityIndicatorSize.large),
        theme: theme,
      ),
    );
    expect(find.byType(GlassActivityIndicatorSpokes), findsNothing);
    expect(
      tester.getSize(find.byType(GlassActivityIndicator)),
      const Size.square(30),
    );
    expect(seen.last.size, GlassActivityIndicatorSize.large);
    expect(seen.last.shown, isTrue);
    expect(find.bySemanticsLabel('Loading...'), findsOneWidget);

    await tester.pumpWidget(
      _app(const GlassActivityIndicator(animating: false), theme: theme),
    );
    expect(seen.last.size, GlassActivityIndicatorSize.medium);
    expect(seen.last.shown, isFalse);
    expect(find.bySemanticsLabel('Loading...'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a builder that keeps the spokes with a color of its own '
      'draws that color', (tester) async {
    await tester.pumpWidget(
      _app(
        GlassActivityIndicator(
          style: GlassActivityIndicatorStyle(
            builder: (context, details) =>
                GlassActivityIndicatorSpokes(details: details, color: _red),
          ),
        ),
      ),
    );
    final indicator = find.byType(GlassActivityIndicator);
    expect(tester.getSize(indicator), const Size(20, 20));
    expect(_rgb(indicator), {0xAA0000});
  });

  testWidgets('spokes handed another image follow it', (tester) async {
    final first = ValueNotifier(0);
    final second = ValueNotifier(4);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Widget spokes(ValueListenable<int> image) => _app(
      GlassActivityIndicatorSpokes(
        details: GlassActivityIndicatorDetails(
          image: image,
          size: GlassActivityIndicatorSize.medium,
          shown: true,
        ),
        color: _red,
      ),
    );
    int brightest() {
      final alphas = [
        for (final paint in _spokes(find.byType(GlassActivityIndicatorSpokes)))
          paint.color.a,
      ];
      return alphas.indexOf(alphas.reduce(math.max));
    }

    RenderObject drawn() =>
        tester.renderObject(find.byType(GlassActivityIndicatorSpokes));

    await tester.pumpWidget(spokes(first));
    expect(brightest(), 0);
    await tester.pumpWidget(spokes(second));
    expect(brightest(), 2);
    first.value = 2;
    expect(drawn().debugNeedsPaint, isFalse, reason: 'the old image is gone');
    second.value = 8;
    expect(drawn().debugNeedsPaint, isTrue);
    await tester.pump();
    expect(brightest(), 4);
  });

  testWidgets('turning paints the indicator alone, not the page it stands on', (
    tester,
  ) async {
    var painted = 0;
    await tester.pumpWidget(
      _app(
        CustomPaint(
          painter: PaintProbe(() => painted++),
          child: const GlassActivityIndicator(),
        ),
      ),
    );
    painted = 0;
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(painted, 0);
  });

  testWidgets('scrolled out of a list it asks for no frames, whoever draws '
      'it, and two frames after it is back it shows the step of one that '
      'never left', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final drawn = <String, int>{};
    GlassActivityIndicator indicator(String name) => GlassActivityIndicator(
      style: GlassActivityIndicatorStyle(
        builder: (context, details) => CustomPaint(
          painter: _ImageProbe(
            details.image,
            (image) => drawn[name] = image,
          ),
          size: const Size.square(20),
        ),
      ),
    );
    Widget app(Widget listed, {Widget? beside}) => _app(
      Column(
        children: [
          SizedBox(
            height: 300,
            child: ListView(
              controller: controller,
              children: [
                SizedBox(height: 40, child: listed),
                const SizedBox(height: 3000),
              ],
            ),
          ),
          ?beside,
        ],
      ),
    );
    await tester.pumpWidget(
      app(indicator('listed'), beside: indicator('beside')),
    );
    await tester.pump(glassPumpStep);
    controller.jumpTo(100);
    await tester.pumpMotionFrames(25);
    final left = drawn['listed'];
    controller.jumpTo(0);
    await tester.pumpMotionFrames(3);
    expect(drawn['beside'], isNot(left));
    expect(drawn['listed'], drawn['beside']);

    controller.jumpTo(100);
    for (final listed in [
      indicator('listed'),
      const GlassActivityIndicator(),
    ]) {
      await tester.pumpWidget(app(listed));
      await tester.expectFramesRest();
      expect(
        find.byType(GlassActivityIndicator, skipOffstage: false),
        findsOneWidget,
      );
    }
  });
}

class _ImageProbe(
  final ValueListenable<int> image,
  final ValueChanged<int> onPaint,
) extends CustomPainter {
  this : super(repaint: image);

  @override
  void paint(Canvas canvas, Size size) => onPaint(image.value);

  @override
  bool shouldRepaint(_ImageProbe oldDelegate) => false;
}
