import 'dart:ui' as ui;

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/source.dart'
    show MotionSourceInternal;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';

const _first = Rect.fromLTWH(10, 20, 30, 40);
const _second = Rect.fromLTWH(100, 200, 50, 60);

Widget _boxes(
  MotionSource source, {
  required bool first,
  required bool second,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      if (first)
        Positioned.fromRect(
          key: const ValueKey('first'),
          rect: _first,
          child: MotionSourceBox(
            source: source,
            child: const ColoredBox(color: Color(0xFF00FF00)),
          ),
        ),
      if (second)
        Positioned.fromRect(
          key: const ValueKey('second'),
          rect: _second,
          child: MotionSourceBox(
            source: source,
            child: const ColoredBox(color: Color(0xFF0000FF)),
          ),
        ),
    ],
  ),
);

class _OtherView(WidgetTester tester) extends TestFlutterView {
  this
    : super(
        view: tester.view,
        platformDispatcher: tester.platformDispatcher,
        display: tester.view.display,
      );

  @override
  int get viewId => 100;

  @override
  void render(ui.Scene scene, {Size? size}) {}

  @override
  void updateSemantics(ui.SemanticsUpdate update) {}
}

void main() {
  testWidgets('of two boxes showing one source the later answers where it '
      'is, and the other once the later leaves', (tester) async {
    final source = MotionSource();
    await tester.pumpWidget(_boxes(source, first: true, second: true));
    expect(source.geometry?.rect, _second);
    await tester.pumpWidget(_boxes(source, first: true, second: false));
    expect(source.geometry?.rect, _first);
    await tester.pumpWidget(_boxes(source, first: false, second: false));
    expect(source.geometry, isNull);
  });

  testWidgets('a box that measures its corners answers them in place of its '
      'own, each time it is asked, and its own where it measures none', (
    tester,
  ) async {
    final source = MotionSource();
    BorderRadius? measured;
    await tester.pumpWidget(
      Center(
        child: MotionSourceBox(
          source: source,
          borderRadius: BorderRadius.circular(4),
          measureBorderRadius: (box) {
            expect(box.size, const Size(80, 40));
            return measured;
          },
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    expect(source.geometry!.borderRadius, BorderRadius.circular(4));
    measured = BorderRadius.circular(20);
    expect(source.geometry!.borderRadius, measured);
  });

  testWidgets('a box a global key moves in a build joins after the others: '
      'it answers where the source is', (tester) async {
    final source = MotionSource();
    final key = GlobalKey();
    Widget moved({required bool padded}) {
      final box = MotionSourceBox(key: key, source: source);
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Positioned.fromRect(
              key: const ValueKey('first'),
              rect: _first,
              child: padded
                  ? Padding(padding: const EdgeInsets.all(5), child: box)
                  : box,
            ),
            Positioned.fromRect(
              key: const ValueKey('second'),
              rect: _second,
              child: MotionSourceBox(source: source),
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(moved(padded: false));
    expect(source.geometry?.rect, _second);
    await tester.pumpWidget(moved(padded: true));
    expect(source.geometry?.rect, _first.deflate(5));
  });

  testWidgets('of boxes in two views the one that joined later answers '
      'where the source is', (tester) async {
    final source = MotionSource();
    final other = _OtherView(tester);
    Widget views({required bool second}) => ViewCollection(
      views: [
        View(
          view: tester.view,
          child: _boxes(source, first: true, second: false),
        ),
        View(
          view: other,
          child: _boxes(source, first: false, second: second),
        ),
      ],
    );
    await tester.pumpWidget(views(second: false), wrapWithView: false);
    expect(source.geometry?.rect, _first);
    await tester.pumpWidget(views(second: true), wrapWithView: false);
    expect(source.geometry?.rect, _second);
  });

  testWidgets('a lease taken before any box shows the source hides the box '
      'that comes later, and the source keeps no box that left', (
    tester,
  ) async {
    final source = MotionSource();
    final release = source.lease();
    expect(source.isHidden, isTrue);
    await tester.pumpWidget(_boxes(source, first: true, second: false));
    final box = find.byType(MotionSourceBox);
    expect(tester.renderObject(box), paintsNothing);
    expect(source.debugViewCount, 1);
    expect(source.geometry?.rect, _first);
    release();
    release();
    expect(source.isHidden, isFalse);
    await tester.pump();
    expect(tester.renderObject(box), isNot(paintsNothing));
    await tester.pumpWidget(_boxes(source, first: false, second: false));
    expect(source.debugViewCount, 0);
  });

  testWidgets('a MotionSourceBox and its box describe the source and '
      'whether it is leased', (tester) async {
    final source = MotionSource(debugLabel: 'card');
    expect(described(MotionSourceBox(source: source)), [
      'source: MotionSource(card)',
    ]);
    expect(
      described(
        MotionSourceBox(
          source: source,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
      ),
      [
        'source: MotionSource(card)',
        'borderRadius: BorderRadius.circular(4.0)',
      ],
    );
    await tester.pumpWidget(_boxes(source, first: true, second: false));
    final box = tester.renderObject(find.byType(MotionSourceBox));
    expect(described(box), isNot(contains('leased')));
    final release = source.lease();
    expect(described(box), contains('leased'));
    release();
  });
}
