import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('it hears while attached and following, and catches up once with '
      'each callback when following turns on', () {
    final a = ValueNotifier(0);
    final b = ValueNotifier(0);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final heard = <String>[];
    void first() => heard.add('first');
    void second() => heard.add('second');
    final follow = MotionFollow.widget(
      following: false,
      heard: [(a, first), (b, first), (b, second)],
    );

    follow.attach();
    a.value = 1;
    expect(heard, isEmpty, reason: 'not following');

    follow.following = true;
    expect(heard, ['first', 'second'], reason: 'each callback once');
    heard.clear();

    a.value = 2;
    expect(heard, ['first']);
    heard.clear();

    follow.hear([(a, second)]);
    expect(heard, isEmpty, reason: 'a swap runs nothing');
    a.value = 3;
    b.value = 3;
    expect(heard, ['second']);
    heard.clear();

    follow.detach();
    a.value = 4;
    follow.attach();
    expect(heard, isEmpty, reason: 'nothing runs at attach');
    a.value = 5;
    expect(heard, ['second']);
    follow.detach();
  });

  testWidgets('a motion that a render object moves while it paints fails, '
      'as paint reads motion and never moves it', (tester) async {
    final value = MotionValue<double>(0);
    await tester.pumpWidget(_Moves(value, inPaint: true));
    expect(
      tester.takeException(),
      isA<FlutterError>().having(
        (error) => error.message,
        'message',
        contains('changed while a render object painted'),
      ),
    );
  });

  testWidgets('a motion moved in layout stays legal: a measure may move one', (
    tester,
  ) async {
    final value = MotionValue<double>(0);
    await tester.pumpWidget(_Moves(value, inPaint: false));
    expect(tester.takeException(), isNull);
    expect(value.target, 1);
  });
}

final class const _Moves(
  final MotionValue<double> value, {
  required final bool inPaint,
}) extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMoves(value, inPaint: inPaint);
}

final class _RenderMoves(
  final MotionValue<double> value, {
  required final bool inPaint,
}) extends RenderBox with RenderMotionFollowMixin {
  @override
  void performLayout() {
    size = constraints.biggest;
    if (!inPaint) value.snap(0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (inPaint) value.snap(0, 1);
  }
}
