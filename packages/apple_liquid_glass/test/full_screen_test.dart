import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({
  required ValueChanged<Object?> onResult,
  VoidCallback? onDismissed,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(
    child: Navigator(
      onGenerateRoute: (_) => PageRouteBuilder<void>(
        pageBuilder: (context, _, _) => Center(
          child: _Below(
            onTap: () => unawaited(
              showGlassFullScreen<String>(
                context: context,
                semanticLabel: 'Player',
                onDismissed: onDismissed,
                builder: (context) => const Center(child: Text('cover')),
              ).then(onResult),
            ),
          ),
        ),
      ),
    ),
  ),
);

class const _Below({required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      GlassButton(onPressed: onTap, child: const Text('below'));
}

class _Counted({required final ValueNotifier<int> repaint})
    extends CustomPainter {
  this : super(repaint: repaint);

  int paints = 0;

  @override
  void paint(Canvas canvas, Size size) => paints++;

  @override
  bool shouldRepaint(_Counted oldDelegate) => false;
}

final class const _Fade(final ValueChanged<FullScreenMotion> onBuild)
    extends GlassFullScreenTransition {
  @override
  MotionAnimation get animation => const Spring.response(0.8);

  @override
  Widget build(BuildContext context, FullScreenMotion motion, Widget page) {
    onBuild(motion);
    return MotionTransition(
      key: const Key('fade'),
      opacity: motion.select((m) => m.progress.clamp(0.0, 1.0)),
      child: page,
    );
  }
}

void main() {
  testWidgets('the page slides up on the critically damped spring of '
      'response 0.344, the page below stops showing once covered, and a pop '
      'slides it down with the result', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Object? result = 'none';
    var dismissed = 0;
    await tester.pumpWidget(
      _app(onResult: (value) => result = value, onDismissed: () => dismissed++),
    );
    await tester.tap(find.text('below'));
    await tester.pump();
    double top() => tester
        .getTopLeft(
          find
              .ancestor(
                of: find.text('cover'),
                matching: find.byType(GlassGround),
              )
              .first,
        )
        .dy;
    final start = tester.binding.clock.now();
    await tester.pumpMotionFrames(7);
    final t = tester.binding.clock.now().difference(start).inMicroseconds / 1e6;
    const omega = 2 * math.pi / 0.344;
    final expected = 874 * (1 + omega * t) * math.exp(-omega * t);
    expect(top(), moreOrLessEquals(expected, epsilon: 0.5));
    expect(find.text('below'), findsOneWidget);
    await tester.settleMotion();
    expect(top(), moreOrLessEquals(0, epsilon: 0.1));
    expect(find.text('below'), findsNothing);
    expect(find.bySemanticsLabel('Player'), findsOneWidget);
    Navigator.of(tester.element(find.text('cover'))).pop('done');
    await tester.pumpMotionFrames(2);
    expect(find.text('below'), findsOneWidget);
    expect(top(), greaterThan(0));
    await tester.settleMotion();
    expect(find.text('cover'), findsNothing);
    expect(result, 'done');
    expect(dismissed, 1);
  });

  testWidgets('with isDismissible false Escape leaves the page up; a '
      'PopScope that vetoes Back calls onDismissAttempt, and onDismissed runs '
      'once the page has gone', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var attempts = 0;
    var dismissed = 0;
    late BuildContext page;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Navigator(
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (context, _, _) {
                page = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    unawaited(
      showGlassFullScreen<void>(
        context: page,
        isDismissible: false,
        onDismissAttempt: () => attempts++,
        onDismissed: () => dismissed++,
        builder: (context) =>
            const PopScope(canPop: false, child: Center(child: Text('cover'))),
      ),
    );
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('cover'), findsOneWidget);
    expect(attempts, 0);
    unawaited(Navigator.maybePop(tester.element(find.text('cover'))));
    await tester.settleMotion();
    expect(find.text('cover'), findsOneWidget);
    expect(attempts, 1);
    expect(dismissed, 0);
    Navigator.pop(tester.element(find.text('cover')));
    await tester.pump();
    expect(dismissed, 0);
    await tester.settleMotion();
    expect(find.text('cover'), findsNothing);
    expect(dismissed, 1);
  });

  testWidgets('over a glass page its bar stays put and shown while the '
      'page slides up and down, and a swipe from the edge does not close '
      'it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: Builder(
          builder: (context) => GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: const Text('Library'),
              trailing: [
                GlassBarItem(
                  icon: const SizedBox(key: Key('open'), width: 22, height: 22),
                  semanticLabel: 'Open',
                  onPressed: () => unawaited(
                    showGlassFullScreen<void>(
                      context: context,
                      builder: (context) => const Center(child: Text('cover')),
                    ),
                  ),
                ),
              ],
            ),
            child: const ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    await tester.pumpMotionFrames(2);
    final title = tester.getRect(find.text('Library'));
    final item = tester.getRect(find.byKey(const Key('open')));
    await tester.tapAt(item.center);
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      expect(tester.getRect(find.text('Library')), title);
      expect(tester.getRect(find.byKey(const Key('open'))), item);
    }
    await tester.settleMotion();
    expect(find.text('cover'), findsOneWidget);
    final edge = await tester.startGesture(const Offset(2, 400));
    for (var x = 10.0; x <= 300; x += 10) {
      await edge.moveTo(Offset(x, 400));
      await tester.pump(glassPumpStep);
    }
    await edge.up();
    await tester.settleMotion();
    expect(find.text('cover'), findsOneWidget);
    Navigator.of(tester.element(find.text('cover'))).pop();
    await tester.pumpMotionFrames(2);
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      expect(tester.getRect(find.text('Library')), title);
    }
    await tester.settleMotion();
    expect(find.text('cover'), findsNothing);
  });

  testWidgets('with opaque false the page below keeps painting under a page '
      'that draws no background, and takes no input while it shows', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final repaint = ValueNotifier(0);
    addTearDown(repaint.dispose);
    final painter = _Counted(repaint: repaint);
    var taps = 0;
    var attempts = 0;
    late BuildContext page;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Navigator(
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (context, _, _) {
                page = context;
                return Column(
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CustomPaint(painter: painter),
                    ),
                    GestureDetector(
                      onTap: () => taps++,
                      child: const SizedBox(
                        key: Key('below'),
                        width: 100,
                        height: 100,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    unawaited(
      showGlassFullScreen<void>(
        context: page,
        opaque: false,
        onDismissAttempt: () => attempts++,
        builder: (context) => const Align(
          alignment: Alignment.bottomCenter,
          child: Text('cover'),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.text('cover'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('cover'), matching: find.byType(GlassGround)),
      findsNothing,
    );
    final before = painter.paints;
    repaint.value++;
    await tester.pump(glassPumpStep);
    expect(painter.paints, before + 1);
    await tester.tapAt(tester.getCenter(find.byKey(const Key('below'))));
    await tester.pumpMotionFrames(2);
    expect(taps, 0);
    expect(attempts, 0);
    expect(find.text('cover'), findsOneWidget);
  });

  testWidgets("a transition of the app's own draws the page at the motion's "
      'progress, which runs on its animation', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final motions = <FullScreenMotion>[];
    final fade = _Fade(motions.add);
    late BuildContext page;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Navigator(
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (context, _, _) {
                page = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    unawaited(
      showGlassFullScreen<void>(
        context: page,
        transition: fade,
        builder: (context) => const Center(child: Text('cover')),
      ),
    );
    await tester.pump();
    final start = tester.binding.clock.now();
    final rest = tester.getTopLeft(find.text('cover'));
    const omega = 2 * math.pi / 0.8;
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      final t =
          tester.binding.clock.now().difference(start).inMicroseconds / 1e6;
      final motion = motions.last;
      expect(
        motion.progress,
        moreOrLessEquals(
          1 - (1 + omega * t) * math.exp(-omega * t),
          epsilon: 0.01,
        ),
        reason: 'frame $i',
      );
      final drawn = tester.widget<MotionTransition>(
        find.byKey(const Key('fade')),
      );
      expect(
        drawn.opacity!.value,
        moreOrLessEquals(motion.progress.clamp(0.0, 1.0)),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('fade')),
          matching: find.text('cover'),
        ),
        findsOneWidget,
      );
      expect(tester.getTopLeft(find.text('cover')), rest);
    }
    expect(motions.toSet(), hasLength(1));
    Navigator.of(tester.element(find.text('cover'))).pop();
    await tester.pumpMotionFrames(2);
    expect(motions.last.progress, lessThan(1));
    expect(tester.getTopLeft(find.text('cover')), rest);
    await tester.settleMotion();
    expect(find.text('cover'), findsNothing);
  });
}
