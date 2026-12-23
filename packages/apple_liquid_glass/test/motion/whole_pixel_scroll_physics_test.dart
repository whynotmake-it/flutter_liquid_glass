import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _ratio = 2.625;

Widget _list(
  ScrollController controller, {
  ScrollPhysics physics = const WholePixelScrollPhysics(
    parent: BouncingScrollPhysics(),
  ),
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: ListView.builder(
    key: ValueKey(physics),
    controller: controller,
    physics: physics,
    itemExtent: 80.3,
    itemCount: 60,
    itemBuilder: (context, index) => Text('$index'),
  ),
);

double _offWhole(double offset) =>
    (offset * _ratio - (offset * _ratio).round()).abs();

void main() {
  testWidgets('a finger and the glide after it move the content by whole '
      'device pixels, never more than half of one off the finger', (
    tester,
  ) async {
    tester.view.devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    Future<(List<double>, List<double>)> fling(ScrollPhysics physics) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_list(controller, physics: physics));
      final under = <double>[];
      final finger = await tester.startGesture(const Offset(200, 500));
      for (var i = 0; i < 40; i++) {
        final by = i < 20 ? 1.13 : 7.77;
        await finger.moveBy(
          Offset(0, -by),
          timeStamp: Duration(milliseconds: 16 * i),
        );
        await tester.pump(const Duration(milliseconds: 16));
        under.add(controller.offset);
      }
      await finger.up(timeStamp: const Duration(milliseconds: 16 * 40));
      final after = <double>[];
      while (controller.position.isScrollingNotifier.value) {
        await tester.pump(const Duration(milliseconds: 16));
        after.add(controller.offset);
      }
      return (under, after);
    }

    const bouncing = BouncingScrollPhysics();
    final (finger, _) = await fling(bouncing);
    final (under, after) = await fling(
      const WholePixelScrollPhysics(parent: bouncing),
    );
    expect(finger.last, greaterThan(100));
    for (final (i, offset) in under.indexed) {
      expect(
        (offset - finger[i]).abs(),
        lessThanOrEqualTo(0.5 / _ratio + 1e-6),
      );
    }
    expect([...under, ...after].map(_offWhole), everyElement(lessThan(1e-6)));
    expect(after.length, greaterThan(10));
    expect(after.last, greaterThan(under.last + 50));
  });

  testWidgets('content pulled past an end comes to rest on it, on a pixel or '
      'between two', (tester) async {
    tester.view.devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller));

    await tester.drag(find.byType(ListView), const Offset(0, 90));
    expect(controller.offset, lessThan(-20));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    controller.jumpTo(controller.position.maxScrollExtent);
    final end = controller.offset;
    expect(_offWhole(end), greaterThan(0.1));
    await tester.drag(find.byType(ListView), const Offset(0, -90));
    expect(controller.offset, greaterThan(end + 20));
    await tester.pumpAndSettle();
    expect(controller.offset, end);
  });

  testWidgets('they scroll as the physics they stand over do, and leave an '
      'offset set from code as it is', (tester) async {
    tester.view.devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _list(
        controller,
        physics: const WholePixelScrollPhysics(parent: ClampingScrollPhysics()),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 90));
    expect(controller.offset, 0);
    controller.jumpTo(100.1);
    await tester.pump();
    expect(controller.offset, 100.1);

    const still = WholePixelScrollPhysics(
      parent: NeverScrollableScrollPhysics(),
    );
    expect(still.allowUserScrolling, isFalse);
    expect(still.allowImplicitScrolling, isFalse);
    await tester.pumpWidget(_list(controller, physics: still));
    final from = controller.offset;
    await tester.drag(find.byType(ListView), const Offset(0, -90));
    expect(controller.offset, from);
  });
}
