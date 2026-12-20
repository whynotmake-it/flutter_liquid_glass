import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/wasted_frames.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Frames past [wastedSeconds] twice over.
const _long = 2 * wastedSeconds * 60;

void main() {
  setUp(MotionClock.debugReset);

  Future<List<String>> printed(Future<void> Function() action) async {
    final lines = <String>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message!);
    try {
      await action();
    } finally {
      debugPrint = print;
    }
    return lines;
  }

  Future<void> drag(WidgetTester tester, {int frames = 70}) async {
    final slider = find.byType(GlassSlider);
    final finger = await tester.startGesture(
      tester.getRect(slider).centerLeft + const Offset(16, 0),
    );
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < frames; i++) {
      await finger.moveBy(const Offset(3, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.settleMotion();
  }

  Widget buttons(int count) => Wrap(
    children: [
      for (var i = 0; i < count; i++)
        GlassButton(onPressed: () {}, child: Text('$i')),
    ],
  );

  group('a drag', () {
    testWidgets('that builds a page of controls names the slider once', (
      tester,
    ) async {
      await tester.pumpWidget(_Page(buttons: buttons));
      final lines = await printed(() async {
        await drag(tester);
        await drag(tester);
      });
      expect(lines, hasLength(1));
      expect(
        lines.single,
        allOf(
          contains('GlassSlider'),
          contains('12 x RawGlassButton'),
          contains('ValueListenableBuilder'),
          contains('debugWarnWastedFrames'),
        ),
      );
    });

    testWidgets('that builds a few controls says nothing', (tester) async {
      await tester.pumpWidget(_Page(count: 4, buttons: buttons));
      expect(await printed(() => drag(tester)), isEmpty);
    });

    testWidgets('whose value a notifier holds says nothing', (tester) async {
      final value = ValueNotifier<double>(0);
      addTearDown(value.dispose);
      await tester.pumpWidget(
        GlassTestApp(
          home: Column(
            children: [
              ValueListenableBuilder(
                valueListenable: value,
                builder: (context, at, _) => GlassSlider(
                  value: at,
                  onChanged: (next) => value.value = next,
                ),
              ),
              buttons(12),
            ],
          ),
        ),
      );
      expect(await printed(() => drag(tester)), isEmpty);
      expect(value.value, greaterThan(0));
    });

    testWidgets('says nothing once silenced', (tester) async {
      debugWarnWastedFrames = false;
      addTearDown(() => debugWarnWastedFrames = true);
      await tester.pumpWidget(_Page(buttons: buttons));
      expect(await printed(() => drag(tester)), isEmpty);
    });
  });

  group('an endless motion', () {
    Future<List<String>> scrolledAway(
      WidgetTester tester, {
      required bool asleep,
    }) async {
      final loop = _Turning();
      final turning = MotionScope(
        motion: loop,
        child: const SizedBox(width: 40, height: 40),
      );
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        GlassTestApp(
          home: ListView(
            controller: scroll,
            children: [
              if (asleep) VisibleTickerMode(child: turning) else turning,
              const SizedBox(height: 4000),
            ],
          ),
        ),
      );
      final seen = await printed(() => tester.pumpMotionFrames(_long));
      expect(seen, isEmpty, reason: 'on the screen');
      scroll.jumpTo(100);
      return printed(() => tester.pumpMotionFrames(_long));
    }

    testWidgets('past the edge of a list is named once', (tester) async {
      final lines = await scrolledAway(tester, asleep: false);
      expect(lines, hasLength(1));
      expect(
        lines.single,
        allOf(
          contains('_Turning'),
          contains('MotionScope'),
          contains('VisibleTickerMode'),
          contains('debugWarnWastedFrames'),
        ),
      );
    });

    testWidgets('a command moves in every frame says nothing', (tester) async {
      final moved = _Moved();
      await tester.pumpWidget(
        Align(
          alignment: const Alignment(4, 0),
          child: RepaintBoundary(
            child: MotionScope(
              motion: moved,
              child: const SizedBox(width: 40, height: 40),
            ),
          ),
        ),
      );
      final lines = await printed(() async {
        for (var i = 0; i < _long; i++) {
          moved.follow(i.toDouble());
          await tester.pump(const Duration(milliseconds: 16));
        }
      });
      expect(lines, isEmpty);
    });

    testWidgets('that comes to rest there says nothing', (tester) async {
      final moved = _Moved();
      await tester.pumpWidget(
        Align(
          alignment: const Alignment(4, 0),
          child: RepaintBoundary(
            child: MotionScope(
              motion: moved,
              child: const SizedBox(width: 40, height: 40),
            ),
          ),
        ),
      );
      moved.spring();
      expect(
        await printed(() => tester.pumpMotionFrames(_long)),
        isEmpty,
      );
    });

    testWidgets('is named after $wastedSeconds s, not before', (tester) async {
      await tester.pumpWidget(
        Align(
          alignment: const Alignment(4, 0),
          child: RepaintBoundary(
            child: MotionScope(
              motion: _Turning(),
              child: const SizedBox(width: 40, height: 40),
            ),
          ),
        ),
      );
      expect(
        await printed(() => tester.pumpMotionFrames(wastedSeconds * 60 - 30)),
        isEmpty,
      );
      expect(
        await printed(() => tester.pumpMotionFrames(60)),
        hasLength(1),
      );
    });

    testWidgets('in the far corner of a bare view says nothing', (
      tester,
    ) async {
      await tester.pumpWidget(
        Align(
          alignment: Alignment.bottomRight,
          child: MotionScope(
            motion: _Turning(),
            child: const SizedBox(width: 40, height: 40),
          ),
        ),
      );
      expect(
        await printed(() => tester.pumpMotionFrames(_long)),
        isEmpty,
      );
    });

    testWidgets('asleep there says nothing', (tester) async {
      expect(await scrolledAway(tester, asleep: true), isEmpty);
    });
  });
}

class const _Page({
  required final Widget Function(int count) buttons,
  final int count = 12,
}) extends StatefulWidget {
  @override
  State<_Page> createState() => _PageState();
}

class _PageState() extends State<_Page> {
  var _value = 0.0;

  @override
  Widget build(BuildContext context) => GlassTestApp(
    home: Column(
      children: [
        GlassSlider(
          value: _value,
          onChanged: (value) => setState(() => _value = value),
        ),
        widget.buttons(widget.count),
      ],
    ),
  );
}

final class _Turning() extends Motion {
  this {
    own(_Turns()).wake(clock.now);
  }
}

final class _Moved() extends Motion {
  late final _at = own(MotionValue<double>(0));

  void follow(double to) => _at.retarget(clock.now, to);

  void spring() => _at.retarget(clock.now, 100);
}

final class _Turns() extends MotionLoop {
  @override
  bool step(double t) => true;
}
