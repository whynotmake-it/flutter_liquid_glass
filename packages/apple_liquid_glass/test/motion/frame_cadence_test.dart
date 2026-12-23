import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/animation/frame_cadence.dart';
import 'package:apple_liquid_glass/src/motion/widgets/frame_cadence_scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _vsync120 = 8333;

class _Stepped() implements MotionStepped {
  final List<double> steps = [];

  @override
  bool stepTo(double time) {
    steps.add(time);
    return true;
  }

  @override
  double? get wakeTime => null;

  @override
  void publish({required bool widgets}) {}

  @override
  bool get hasWidgetFollowers => false;
}

// Runs [count] vsyncs [period] microseconds apart after [start]; which draw.
List<bool> _run(
  CadencePolicy policy, {
  required int count,
  int period = _vsync120,
  int start = 0,
  void Function(int)? before,
}) => [
  for (var i = 0; i < count; i++) ...[
    () {
      before?.call(i);
      return policy.draws(Duration(microseconds: start + i * period));
    }(),
  ],
];

void main() {
  test(
    'a 120 Hz display draws every second vsync while nothing moves fast',
    () {
      final drawn = _run(CadencePolicy(), count: 9);
      expect(drawn, [true, false, true, false, true, false, true, false, true]);
    },
  );

  test('60 Hz and 90 Hz displays draw every vsync', () {
    expect(
      _run(CadencePolicy(), count: 8, period: 16667),
      everyElement(isTrue),
    );
    expect(
      _run(CadencePolicy(), count: 8, period: 11111),
      everyElement(isTrue),
    );
  });

  test('a 144 Hz display draws every second vsync', () {
    final drawn = _run(CadencePolicy(), count: 7, period: 6944);
    expect(drawn, [true, false, true, false, true, false, true]);
  });

  test('a 96 Hz display draws every second vsync and is fast', () {
    final policy = CadencePolicy();
    final drawn = _run(policy, count: 5, period: 10417);
    expect(drawn, [true, false, true, false, true]);
    expect(policy.fast, isTrue);
    final ninety = CadencePolicy();
    _run(ninety, count: 3, period: 11111);
    expect(ninety.fast, isFalse);
  });

  test('speed from 720 px/s draws every vsync until 64 ms after it stops, '
      'whatever the rate', () {
    final policy = CadencePolicy();
    _run(policy, count: 4);
    policy.speed(1000);
    final drawn = _run(policy, count: 12, start: 4 * _vsync120);
    expect(drawn.take(8), everyElement(isTrue));
    expect(drawn.skip(8), contains(false));

    final fast = CadencePolicy();
    _run(fast, count: 4, period: 6944);
    fast.speed(1000);
    final at144 = _run(fast, count: 14, start: 4 * 6944, period: 6944);
    expect(at144.take(10), everyElement(isTrue));
    expect(at144.skip(10), contains(false));
  });

  test('five slow updates drop a fast scroll at once; fewer do not', () {
    final policy = CadencePolicy();
    _run(policy, count: 4);
    policy.speed(1000);
    for (var i = 0; i < 4; i++) {
      policy.speed(100);
    }
    expect(
      _run(policy, count: 4, start: 4 * _vsync120),
      everyElement(isTrue),
    );
    policy.speed(1000);
    for (var i = 0; i < 5; i++) {
      policy.speed(100);
    }
    expect(_run(policy, count: 4, start: 8 * _vsync120), contains(false));
  });

  test(
    'a motion that needs the full rate holds every vsync while it moves',
    () {
      final policy = CadencePolicy();
      _run(policy, count: 4);
      expect(
        _run(
          policy,
          count: 20,
          start: 4 * _vsync120,
          before: (_) => policy.hold(),
        ),
        everyElement(isTrue),
      );
    },
  );

  test('a slow report does not end a motion hold', () {
    final policy = CadencePolicy();
    _run(policy, count: 4);
    policy.hold();
    for (var i = 0; i < 6; i++) {
      policy.speed(10);
    }
    expect(_run(policy, count: 4, start: 4 * _vsync120), everyElement(isTrue));
  });

  test('a touch draws the next vsync', () {
    final policy = CadencePolicy();
    final drawn = _run(policy, count: 3);
    expect(drawn.last, isTrue);
    policy.drawNext();
    expect(_run(policy, count: 1, start: 3 * _vsync120).single, isTrue);
  });

  test('a scroll reads its speed over the gap between drawn frames', () {
    final policy = CadencePolicy();
    _run(policy, count: 5);
    // 16.67 ms between drawn frames: 12 device pixels are 720 px/s.
    policy.scrolled(-12.1);
    expect(_run(policy, count: 4, start: 5 * _vsync120), everyElement(isTrue));
  });

  test('a second frame of one timestamp leaves the measured rate', () {
    final policy = CadencePolicy();
    _run(policy, count: 4);
    _run(policy, count: 1, start: 3 * _vsync120);
    policy.hold();
    final drawn = _run(policy, count: 12, start: 4 * _vsync120);
    expect(drawn.take(8), everyElement(isTrue));
    expect(drawn.skip(8), contains(false));
  });

  test('a slow scroll drawn twice at one timestamp stays slow', () {
    final policy = CadencePolicy();
    _run(policy, count: 5);
    policy.drawNext();
    expect(_run(policy, count: 1, start: 4 * _vsync120).single, isTrue);
    policy.scrolled(1);
    expect(_run(policy, count: 4, start: 5 * _vsync120), contains(false));
  });

  group('a device that cannot keep up', () {
    void frames(
      CadencePolicy policy,
      int count, {
      required Duration raster,
      Duration build = Duration.zero,
    }) {
      for (var i = 0; i < count; i++) {
        policy.timed(
          vsync: Duration(microseconds: i * _vsync120),
          build: build,
          raster: raster,
        );
      }
    }

    test('stays at the lower rate for a while', () {
      final policy = CadencePolicy();
      _run(policy, count: 4);
      frames(policy, 40, raster: const Duration(milliseconds: 10));
      final drawn = _run(
        policy,
        count: 4,
        start: 4 * _vsync120,
        before: (_) => policy.speed(5000),
      );
      expect(drawn, contains(false));

      final later = _run(
        policy,
        count: 4,
        start: 31 * 1000000,
        before: (_) => policy.speed(5000),
      );
      expect(later.skip(1), everyElement(isTrue));
    });

    test('a device that keeps up stays at the full rate', () {
      final policy = CadencePolicy();
      _run(policy, count: 4);
      frames(policy, 60, raster: const Duration(milliseconds: 4));
      expect(
        _run(
          policy,
          count: 4,
          start: 4 * _vsync120,
          before: (_) => policy.speed(5000),
        ),
        everyElement(isTrue),
      );
    });

    test('two frames of one timestamp miss nothing', () {
      final policy = CadencePolicy();
      _run(policy, count: 4);
      for (var i = 0; i < 80; i++) {
        policy.timed(
          vsync: Duration(microseconds: i ~/ 2 * _vsync120),
          build: Duration.zero,
          raster: const Duration(milliseconds: 4),
        );
      }
      expect(
        _run(
          policy,
          count: 4,
          start: 4 * _vsync120,
          before: (_) => policy.speed(5000),
        ),
        everyElement(isTrue),
      );
    });

    test('a 96 Hz display counts its missed frames', () {
      final policy = CadencePolicy();
      _run(policy, count: 4, period: 10417);
      for (var i = 0; i < 40; i++) {
        policy.timed(
          vsync: Duration(microseconds: i * 10417),
          build: Duration.zero,
          raster: const Duration(milliseconds: 12),
        );
      }
      expect(
        _run(
          policy,
          count: 4,
          start: 4 * 10417,
          period: 10417,
          before: (_) => policy.speed(5000),
        ),
        contains(false),
      );
    });

    test('frames at the lower rate are not counted against it', () {
      final policy = CadencePolicy();
      _run(policy, count: 4);
      for (var i = 0; i < 40; i++) {
        policy.timed(
          vsync: Duration(microseconds: i * 16667),
          build: Duration.zero,
          raster: const Duration(milliseconds: 12),
        );
      }
      expect(
        _run(
          policy,
          count: 4,
          start: 4 * _vsync120,
          before: (_) => policy.speed(5000),
        ),
        everyElement(isTrue),
      );
    });
  });

  testWidgets(
    'the frame clock wraps the draw before the cadence and again after it: '
    "a frame the cadence draws runs the clock's phases once before its draw, "
    'one it skips neither begins nor draws, a replaced clock gives the '
    "cadence's draw back, and once its start stops every vsync draws",
    (tester) async {
      await tester.pumpWidget(const SizedBox());
      final binding = tester.binding;
      final dispatcher = binding.platformDispatcher;
      final base = binding.currentSystemFrameTimeStamp;
      final driver = _Stepped();
      MotionClock.instance.startStepping(driver);
      // The test binding pumps its frames itself and refuses to schedule one
      // while the engine's callbacks are set: they are set here so the clock
      // and the cadence wrap them as in an app, and each frame schedules the
      // next with them taken off for that call.
      void unhooked(VoidCallback body) {
        final begin = dispatcher.onBeginFrame;
        final draw = dispatcher.onDrawFrame;
        dispatcher.onBeginFrame = null;
        dispatcher.onDrawFrame = null;
        body();
        dispatcher.onBeginFrame = begin;
        dispatcher.onDrawFrame = draw;
      }

      var begun = 0;
      final stepsAtDraw = <int>[];
      dispatcher.onBeginFrame = (stamp) {
        begun++;
        binding.handleBeginFrame(stamp);
        unhooked(binding.scheduleFrame);
      };
      dispatcher.onDrawFrame = () {
        stepsAtDraw.add(driver.steps.length);
        binding.handleDrawFrame();
      };
      addTearDown(() {
        dispatcher.onBeginFrame = null;
        dispatcher.onDrawFrame = null;
      });
      void vsync(int index) {
        dispatcher.onBeginFrame!(
          base + Duration(microseconds: (index + 1) * _vsync120),
        );
        dispatcher.onDrawFrame!();
      }

      FrameCadence.instance.start();
      var started = true;
      addTearDown(() {
        if (started) FrameCadence.instance.stop();
      });
      vsync(0);
      final cadenceDraw = dispatcher.onDrawFrame;
      final steps = driver.steps.length;
      expect(stepsAtDraw, [steps]);
      vsync(1);
      expect(begun, 2);
      expect(stepsAtDraw, [steps, steps + 1]);
      expect(identical(dispatcher.onDrawFrame, cadenceDraw), isFalse);
      vsync(2);
      expect(begun, 2);
      expect(stepsAtDraw, [steps, steps + 1]);
      expect(driver.steps, hasLength(steps + 1));
      vsync(3);
      expect(begun, 3);
      expect(stepsAtDraw, [steps, steps + 1, steps + 2]);
      MotionClock.instance.stopStepping(driver);
      MotionClock.instance = ManualMotionClock();
      expect(identical(dispatcher.onDrawFrame, cadenceDraw), isTrue);
      vsync(5);
      expect(begun, 4);
      expect(stepsAtDraw, [steps, steps + 1, steps + 2, steps + 2]);
      vsync(6);
      expect(begun, 4);
      FrameCadence.instance.stop();
      started = false;
      vsync(7);
      vsync(8);
      expect(begun, 6);
      dispatcher.onBeginFrame = null;
      dispatcher.onDrawFrame = null;
    },
  );

  testWidgets('the cadence runs while a scope is in the tree, and a scope '
      'keeps its subtree when a scope around it goes', (tester) async {
    final inner = GlobalKey();
    final probe = GlobalKey<_ProbeState>();
    Widget app({required bool outer, required int tick}) {
      final scope = FrameCadenceScope(
        key: inner,
        child: _Probe(tick, key: probe),
      );
      return outer ? FrameCadenceScope(child: scope) : Center(child: scope);
    }

    expect(FrameCadence.instance.isRunning, isFalse);
    await tester.pumpWidget(app(outer: true, tick: 0));
    expect(FrameCadence.instance.isRunning, isTrue);
    final state = probe.currentState;
    await tester.pumpWidget(app(outer: false, tick: 1));
    expect(probe.currentState, same(state));
    expect(FrameCadence.instance.isRunning, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(FrameCadence.instance.isRunning, isFalse);
  });
}

class const _Probe(final int tick, {super.key}) extends StatefulWidget {
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState() extends State<_Probe> {
  @override
  Widget build(BuildContext context) => const SizedBox();
}
