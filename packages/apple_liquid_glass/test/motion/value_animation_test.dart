import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a value read as an Animation drives an SDK transition and '
      'tells when it moves and when it rests', (tester) async {
    final opacity = MotionValue<double>(0);
    final animation = opacity.asAnimation;
    expect(identical(animation, opacity.asAnimation), isTrue);
    final statuses = <AnimationStatus>[];
    animation.addStatusListener(statuses.add);
    addTearDown(() => animation.removeStatusListener(statuses.add));
    expect(animation.status, AnimationStatus.completed);

    await tester.pumpWidget(
      FadeTransition(opacity: animation, child: const SizedBox.square()),
    );
    withAnimation(
      const TimingCurve.linear(duration: 1),
      () => opacity.target = 1,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final layer = tester.layers.whereType<OpacityLayer>().single;
    expect(layer.alpha, closeTo(128, 3));
    expect(statuses, [AnimationStatus.forward]);

    await tester.pump(const Duration(seconds: 1));
    expect(animation.value, 1);
    expect(statuses, [AnimationStatus.forward, AnimationStatus.completed]);
  });
}
