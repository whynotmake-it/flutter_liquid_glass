import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';

/// A box that fades for as long as it is in the tree, and says each value it
/// ticks.
class const _Pulse(final List<double> ticks) extends StatefulWidget {
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState() extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(() => widget.ticks.add(_pulse.value));

  @override
  void initState() {
    super.initState();
    _pulse.repeat().ignore();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 40, width: double.infinity);
}

Widget _app(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: child,
);

void main() {
  late List<double> ticks;
  late Widget pulse;

  setUp(() {
    ticks = [];
    pulse = VisibleTickerMode(child: _Pulse(ticks));
  });

  testWidgets('on the screen it runs every frame', (tester) async {
    await tester.pumpWidget(_app(Align(child: pulse)));
    expect(await framesDrawn(tester), 60);
  });

  testWidgets('a row a list keeps past its edge stops, and runs on from '
      'where it would be once it is back', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        ListView(
          controller: controller,
          children: [pulse, const SizedBox(height: 3000)],
        ),
      ),
    );
    expect(await framesDrawn(tester), 60);

    controller.jumpTo(100);
    await pumpFrames(tester, 3);
    expect(find.byType(_Pulse, skipOffstage: false), findsOneWidget);
    ticks.clear();
    expect(await framesDrawn(tester), 0);
    expect(ticks, isEmpty);

    controller.jumpTo(39);
    await pumpFrames(tester, 3);
    // 60 frames on the screen, 3 and 60 off it and 3 back on it, 16 ms each,
    // from the first tick on.
    expect(ticks.last, moreOrLessEquals((125 * 0.016) % 1, epsilon: 0.04));
    expect(await framesDrawn(tester), 60);
  });

  testWidgets('what a clip cuts away stops, though it is painted', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        CustomScrollView(
          controller: controller,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [pulse, const SizedBox(height: 3000)],
              ),
            ),
          ],
        ),
      ),
    );
    expect(await framesDrawn(tester), 60);
    controller.jumpTo(60);
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 0);
    controller.jumpTo(20);
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 60);
  });

  testWidgets('what lies outside the window stops', (tester) async {
    Widget at(double left) => _app(
      Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: left, top: 0, width: 100, child: pulse),
        ],
      ),
    );
    await tester.pumpWidget(at(900));
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 0);
    await tester.pumpWidget(at(790));
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 60);
  });

  for (final (name, hidden) in <(String, Widget Function(Widget, bool))>[
    ('Offstage', (child, hidden) => Offstage(offstage: hidden, child: child)),
    (
      'an opacity of zero',
      (child, hidden) => Opacity(opacity: hidden ? 0 : 1, child: child),
    ),
    (
      'a MotionVisibility that hides',
      (child, hidden) =>
          MotionVisibility(visible: ValueNotifier(!hidden), child: child),
    ),
  ]) {
    testWidgets('under $name it stops, from the first frame on', (
      tester,
    ) async {
      await tester.pumpWidget(_app(Align(child: hidden(pulse, true))));
      await pumpFrames(tester, 3);
      expect(await framesDrawn(tester), 0);
      await tester.pumpWidget(_app(Align(child: hidden(pulse, false))));
      await pumpFrames(tester, 3);
      expect(await framesDrawn(tester), 60);
      await tester.pumpWidget(_app(Align(child: hidden(pulse, true))));
      await pumpFrames(tester, 3);
      expect(await framesDrawn(tester), 0);
    });
  }

  testWidgets('an endless effect of a MotionSymbol stops with its row', (
    tester,
  ) async {
    final motion = SymbolEffectMotion()..add(0, const BreatheSymbolEffect());
    Widget at(double left) => _app(
      Stack(
        children: [
          Positioned(
            left: left,
            child: MotionSymbol(
              motion: motion,
              child: const SizedBox.square(dimension: 40),
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(at(0));
    expect(await framesDrawn(tester), 60);
    await tester.pumpWidget(at(-100));
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 0);
    await tester.pumpWidget(at(0));
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 60);
  });

  testWidgets('a muted TickerMode over it keeps it muted', (tester) async {
    await tester.pumpWidget(
      _app(TickerMode(enabled: false, child: Align(child: pulse))),
    );
    await pumpFrames(tester, 3);
    expect(await framesDrawn(tester), 0);
  });

  testWidgets('a page around it that paints again leaves it running, and '
      'builds it no more than once', (tester) async {
    await tester.pumpWidget(_app(Align(child: pulse)));
    await pumpFrames(tester, 3);
    final builds = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => builds.add(element.widget);
    final align = tester.renderObject(find.byType(Align));
    for (var i = 0; i < 10; i++) {
      align.markNeedsPaint();
      await tester.pump(frame);
    }
    debugOnRebuildDirtyWidget = null;
    expect(builds, isEmpty);
  });
}
