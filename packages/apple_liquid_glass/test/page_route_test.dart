import 'dart:async';
import 'dart:convert';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/device_time.dart';
import 'support/fixtures.dart';
import 'support/windows.dart';

Widget _app(
  GlobalKey<NavigatorState> navigator, {
  bool reduceMotion = false,
  TextDirection direction = TextDirection.ltr,
  GlassFormFactor? formFactor,
  bool liquid = false,
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: Directionality(
      textDirection: direction,
      child: GlassEnvironmentOverride(
        formFactor: formFactor,
        child: liquid
            ? GlassScope(renderer: const LiquidGlassRenderer(), child: child!)
            : GlassTestScope(child: child!),
      ),
    ),
  ),
  home: const ColoredBox(
    color: Color(0xFFFFFFFF),
    child: Center(child: Text('Home')),
  ),
);

Widget _page(String text) => ColoredBox(
  color: const Color(0xFFEEEEEE),
  child: Center(child: Text(text)),
);

Future<void> _swipe(
  WidgetTester tester,
  Duration Function() now,
  Offset from,
  Offset by, {
  int steps = 12,
}) async {
  final gesture = await tester.createGesture();
  await gesture.down(from, timeStamp: now());
  for (var i = 0; i < steps; i++) {
    await tester.pump(glassPumpStep);
    await gesture.moveBy(by / steps.toDouble(), timeStamp: now());
  }
  await gesture.up(timeStamp: now());
}

// A page that scrolls, with [control] 300 points down, [inset] from its
// leading edge, and a list's worth of room below it.
Widget _scrolling(
  Widget control, {
  double inset = 40,
  ScrollController? scroll,
}) => ColoredBox(
  color: const Color(0xFFEEEEEE),
  child: CustomScrollView(
    controller: scroll,
    slivers: [
      const SliverToBoxAdapter(child: SizedBox(height: 300)),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: inset),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: control,
          ),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 2000)),
    ],
  ),
);

/// A control that follows a sideways drag: how it is built around its value,
/// where a finger takes it, how far a rightward drag goes and the value the
/// drag leaves.
final class const _Tracking(
  final String name, {
  required final Object? initial,
  required final Object? dragged,
  required final Widget Function(Object? value, ValueChanged<Object?> changed)
  build,
  required final Offset Function(Rect box) grab,
  required final double Function(Rect box) travel,
}) {}

final _tracking = [
  _Tracking(
    'slider thumb',
    initial: 0.5,
    dragged: 1.0,
    build: (value, changed) => SizedBox(
      width: 300,
      child: GlassSlider(value: value! as double, onChanged: changed),
    ),
    grab: (box) => box.center,
    travel: (box) => 200,
  ),
  _Tracking(
    'switch knob',
    initial: false,
    dragged: true,
    build: (value, changed) =>
        GlassSwitch(value: value! as bool, onChanged: changed),
    grab: (box) => box.centerLeft + Offset(box.height / 2, 0),
    travel: (box) => box.width,
  ),
  _Tracking(
    'segmented control lens',
    initial: 'A',
    dragged: 'C',
    build: (value, changed) => SizedBox(
      width: 300,
      child: GlassSegmentedControl<String>(
        segments: const [
          GlassSegment(value: 'A', label: Text('A')),
          GlassSegment(value: 'B', label: Text('B')),
          GlassSegment(value: 'C', label: Text('C')),
        ],
        groupValue: value! as String,
        onChanged: changed,
      ),
    ),
    grab: (box) => box.centerLeft + Offset(box.width / 6, 0),
    travel: (box) => box.width * 2 / 3,
  ),
  _Tracking(
    'stepper',
    initial: 5.0,
    dragged: 6.0,
    build: (value, changed) =>
        GlassStepper(value: value! as double, onChanged: changed),
    grab: (box) => box.centerLeft + Offset(box.width / 4, 0),
    travel: (box) => box.width / 2,
  ),
];

double _x(WidgetTester tester, String text) =>
    tester.getCenter(find.text(text)).dx;

void main() {
  testWidgets('a push slides the page in over the page below, which moves '
      'aside by the width less 0.7 of it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    var pushed = false;
    unawaited(
      navigator.currentState!
          .push(GlassPageRoute<void>(builder: (_) => _page('Next')))
          .then((_) => pushed = true),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(_x(tester, 'Next'), greaterThan(201));
    expect(_x(tester, 'Home'), lessThan(201));
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);
    expect(find.text('Home'), findsNothing);
    final route = ModalRoute.of(tester.element(find.text('Next')))!;
    expect(route.animation!.status, AnimationStatus.completed);
    expect(pushed, isFalse);
  });

  testWidgets('the page below sits 121 points aside under a page that '
      'covers it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    final route = GlassPageRoute<void>(builder: (_) => _page('Next'));
    unawaited(navigator.currentState!.push(route));
    await tester.settleMotion();
    route.beginInteraction();
    await tester.pump();
    expect(_x(tester, 'Home'), 201 - 121);
    route.endInteraction();
    await tester.pump();
  });

  testWidgets('the page below keeps its state under a pushed page and '
      'after the pop', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    final home = tester.element(find.text('Home'));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.settleMotion();
    expect(tester.element(find.text('Home', skipOffstage: false)), home);
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(tester.element(find.text('Home')), home);
  });

  testWidgets('a drag back past where the swipe began draws the page '
      'rubber banded where its glass and taps are', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, liquid: true));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => ColoredBox(
            color: const Color(0xFFEEEEEE),
            child: Center(
              child: GlassButton(onPressed: () {}, child: const Text('Next')),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final now = pinDeviceTime(tester);
    final gesture = await tester.createGesture();
    await gesture.down(const Offset(6, 400), timeStamp: now());
    Future<void> glide(double by) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(glassPumpStep);
        await gesture.moveBy(Offset(by / 12, 0), timeStamp: now());
      }
    }

    await glide(120);
    expect(_x(tester, 'Next'), greaterThan(201 + 60));
    await glide(-126);
    for (var i = 0; i < 6; i++) {
      await tester.pump(glassPumpStep);
      await gesture.moveBy(Offset.zero, timeStamp: now());
    }
    expect(_x(tester, 'Next'), lessThan(201 - 5));
    await gesture.up(timeStamp: now());
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);
  });

  testWidgets('a pop without a finger slides the page out, then it goes', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    String? result;
    unawaited(
      navigator.currentState!
          .push(GlassPageRoute<String>(builder: (_) => _page('Next')))
          .then((value) => result = value),
    );
    await tester.settleMotion();
    navigator.currentState!.pop('done');
    await tester.pump();
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(_x(tester, 'Next'), greaterThan(201));
    expect(find.text('Home'), findsOneWidget);
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
    expect(_x(tester, 'Home'), 201);
    expect(result, 'done');
  });

  testWidgets('a flick from the leading edge pops the page; held still '
      'before the release it returns', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.settleMotion();
    final now = pinDeviceTime(tester);

    Future<TestGesture> flick() async {
      final gesture = await tester.createGesture();
      await gesture.down(const Offset(10, 400), timeStamp: now());
      for (var i = 0; i < 5; i++) {
        await tester.pump(glassPumpStep);
        await gesture.moveBy(const Offset(20, 0), timeStamp: now());
      }
      await tester.pump(glassPumpStep);
      return gesture;
    }

    final held = await flick();
    expect(find.text('Home'), findsOneWidget);
    expect(_x(tester, 'Next'), greaterThan(201 + 60));
    // A finger held still on glass still reports where it is.
    for (var i = 0; i < 25; i++) {
      await tester.pump(glassPumpStep);
      await held.moveBy(Offset.zero, timeStamp: now());
    }
    await held.up(timeStamp: now());
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);
    expect(find.text('Home'), findsNothing);

    final flung = await flick();
    await flung.up(timeStamp: now());
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
    expect(_x(tester, 'Home'), 201);
  });

  group('the leading edge', () {
    Future<void> pushed(
      WidgetTester tester,
      Size size,
      GlassFormFactor formFactor,
    ) async {
      final pixels = formFactor == GlassFormFactor.phone ? 3.0 : 2.0;
      tester.view.physicalSize = size * pixels;
      tester.view.devicePixelRatio = pixels;
      addTearDown(tester.view.reset);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(navigator, formFactor: formFactor));
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(builder: (_) => _page('Next')),
        ),
      );
      await tester.settleMotion();
    }

    // A finger that touches at [x] and moves 25 points along after [wait]
    // seconds: whether the page has started to follow.
    Future<bool> follows(WidgetTester tester, double x, {int wait = 0}) async {
      final now = pinDeviceTime(tester);
      final rest = _x(tester, 'Next');
      final gesture = await tester.createGesture();
      await gesture.down(Offset(x, 400), timeStamp: now());
      for (var i = 0; i < wait; i++) {
        await tester.pump(glassPumpStep);
        await gesture.moveBy(Offset.zero, timeStamp: now());
      }
      for (var i = 0; i < 5; i++) {
        await tester.pump(glassPumpStep);
        await gesture.moveBy(const Offset(5, 0), timeStamp: now());
      }
      await tester.pump(glassPumpStep);
      final moved = _x(tester, 'Next') > rest + 1;
      await gesture.up(timeStamp: now());
      await tester.settleMotion();
      return moved;
    }

    testWidgets('is 9 percent of a phone and 13 points elsewhere', (
      tester,
    ) async {
      await pushed(tester, const Size(402, 874), GlassFormFactor.phone);
      expect(await follows(tester, 20), isTrue);
      await pushed(tester, const Size(1032, 1376), GlassFormFactor.tablet);
      expect(await follows(tester, 10), isTrue);
      expect(
        await follows(tester, 20),
        isFalse,
        reason: 'past 13 points the content swipe waits for 30',
      );
    });

    testWidgets('gives up a swipe that drifts along the edge before it has '
        'gone 15 points in: 45.2 points at once, 20 from 0.28 s', (
      tester,
    ) async {
      Future<bool> swipe(Offset step, {int wait = 0, int moves = 6}) async {
        final now = pinDeviceTime(tester);
        final rest = _x(tester, 'Next');
        final gesture = await tester.createGesture();
        await gesture.down(const Offset(10, 400), timeStamp: now());
        for (var i = 0; i < wait; i++) {
          await tester.pump(glassPumpStep);
          await gesture.moveBy(Offset.zero, timeStamp: now());
        }
        for (var i = 0; i < moves; i++) {
          await tester.pump(glassPumpStep);
          await gesture.moveBy(step, timeStamp: now());
        }
        await tester.pump(glassPumpStep);
        final moved = _x(tester, 'Next') > rest + 1;
        await gesture.up(timeStamp: now());
        await tester.settleMotion();
        return moved;
      }

      await pushed(tester, const Size(402, 874), GlassFormFactor.phone);
      expect(await swipe(const Offset(4, 12)), isTrue);
      expect(await swipe(const Offset(3, 16)), isFalse);
      expect(await swipe(const Offset(2, 1), wait: 20, moves: 12), isTrue);
      expect(await swipe(const Offset(2, 8), wait: 20, moves: 12), isFalse);
    });

    testWidgets('begins where an iPhone 16 Pro began its pop, 15 points in, '
        'after a quick start and a 0.6 s rest on the edge alike, the page a '
        'step along at once', (
      tester,
    ) async {
      final fixture = jsonDecode(
        Fixtures.read(
          'test/fixtures/ios27-device/navigation/'
          'release-decision.json',
        ),
      ) as Map<String, Object?>;
      final edge = [
        for (final raw in fixture['captures']! as List<Object?>)
          if (raw
              case {
                'name': final String name,
                'start': [final num x, _],
              }
              when name.startsWith('repeat-1/') && x < 13)
            raw as Map<String, Object?>,
      ];
      expect(edge, hasLength(5));
      await pushed(tester, const Size(402, 874), GlassFormFactor.phone);
      for (final capture in edge) {
        final now = pinDeviceTime(tester);
        final rest = _x(tester, 'Next');
        final points = [
          for (final p in capture['points']! as List<Object?>)
            [for (final v in p! as List<Object?>) (v! as num).toDouble()],
        ];
        final gesture = await tester.createGesture();
        await gesture.down(const Offset(3, 655.67), timeStamp: now());
        var last = 0.0;
        var moved = -1;
        var shift = 0.0;
        for (var i = 1; i < points.length && moved < 0; i++) {
          await tester.pump(
            Duration(microseconds: ((points[i][0] - last) * 1e6).round()),
          );
          last = points[i][0];
          await gesture.moveTo(
            Offset(3 + points[i][1], 655.67 + points[i][2]),
            timeStamp: now(),
          );
          await tester.pump();
          if (_x(tester, 'Next') > rest + 0.5) {
            moved = i;
            shift = _x(tester, 'Next') - rest;
          }
        }
        await gesture.cancel();
        await tester.settleMotion();
        expect(
          moved,
          capture['begin']! as int,
          reason:
              '${capture['name']}: the page moves on the move that '
              'begins the pop',
        );
        expect(
          shift,
          moreOrLessEquals(
            (capture['beginProgress']! as num) * 402,
            epsilon: 0.05,
          ),
          reason: "${capture['name']}: by that move's step",
        );
      }
    });
  });

  testWidgets('a pop asked for under a finger or while the page returns '
      'takes the page out', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.settleMotion();
    final now = pinDeviceTime(tester);

    final gesture = await tester.createGesture();
    await gesture.down(const Offset(10, 400), timeStamp: now());
    for (var i = 0; i < 4; i++) {
      await tester.pump(glassPumpStep);
      await gesture.moveBy(const Offset(10, 0), timeStamp: now());
    }
    await tester.pump(glassPumpStep);
    navigator.currentState!.pop();
    await tester.pump(glassPumpStep);
    expect(find.text('Next'), findsOneWidget);
    await gesture.up(timeStamp: now());
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);

    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Again')),
      ),
    );
    await tester.settleMotion();
    final again = await tester.createGesture();
    await again.down(const Offset(10, 400), timeStamp: now());
    for (var i = 0; i < 10; i++) {
      await tester.pump(glassPumpStep);
      await again.moveBy(const Offset(3, 0), timeStamp: now());
    }
    await again.up(timeStamp: now());
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(_x(tester, 'Again'), greaterThan(201));
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(find.text('Again'), findsNothing);
    expect(_x(tester, 'Home'), 201);
  });

  testWidgets('a swipe along the page pops it from anywhere; a steep or '
      'backward one does not', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.settleMotion();
    final now = pinDeviceTime(tester);
    await _swipe(tester, now, const Offset(200, 400), const Offset(-150, 0));
    await _swipe(tester, now, const Offset(200, 400), const Offset(100, 100));
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);
    expect(find.text('Home'), findsNothing);
    await _swipe(tester, now, const Offset(200, 400), const Offset(150, 30));
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('the page keeps its taps, and its vertical list keeps drags '
      'steeper than its slop allows', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    var taps = 0;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => ColoredBox(
            color: const Color(0xFFEEEEEE),
            child: ListView(
              controller: scroll,
              children: [
                GestureDetector(
                  onTap: () => taps++,
                  child: const SizedBox(height: 100, child: Text('Row')),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final now = pinDeviceTime(tester);
    await tester.tap(find.text('Row'));
    await tester.pump();
    expect(taps, 1);
    await _swipe(tester, now, const Offset(200, 600), const Offset(150, -150));
    await tester.settleMotion();
    expect(scroll.offset, greaterThan(0));
    expect(find.text('Home'), findsNothing);
    await _swipe(tester, now, const Offset(200, 600), const Offset(200, -40));
    await tester.settleMotion();
    expect(find.text('Row', skipOffstage: false), findsNothing);
  });

  testWidgets('under Reduce Motion a push cross-fades instead of sliding', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, reduceMotion: true));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(_x(tester, 'Next'), 201);
    expect(_x(tester, 'Home'), 201);
    final fades = tester.layers.whereType<OpacityLayer>().map(
      (layer) => layer.alpha!,
    );
    expect(fades.where((alpha) => alpha > 0 && alpha < 255), hasLength(2));
    await tester.settleMotion();
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('the page builds in the build phase, outside any layout', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator));
    var underLayout = true;
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (context) {
            underLayout =
                context.findAncestorWidgetOfExactType<LayoutBuilder>() != null;
            return _page('Next');
          },
        ),
      ),
    );
    await tester.pump();
    expect(underLayout, isFalse);
  });

  test('a transition counts from the call, or a period before a late first '
      'frame', () {
    expect(
      PageMotion.transitionOrigin(
        call: 1,
        firstFrame: 1.016,
        framePeriod: 1 / 60,
      ),
      1,
    );
    expect(
      PageMotion.transitionOrigin(
        call: 1,
        firstFrame: 1.1,
        framePeriod: 1 / 60,
      ),
      closeTo(1.1 - 1 / 60, 1e-12),
    );
    expect(
      PageMotion.transitionOrigin(call: 1, firstFrame: 1.1, framePeriod: null),
      1,
    );
  });

  testWidgets('right to left, the page slides in from the left', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, direction: TextDirection.rtl));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(_x(tester, 'Next'), lessThan(201));
    expect(_x(tester, 'Home'), greaterThan(201));
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);
  });

  testWidgets('right to left, a flick from the right edge pops the page and '
      'a swipe along the page pops it leftward only', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, direction: TextDirection.rtl));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Next')),
      ),
    );
    await tester.settleMotion();
    final now = pinDeviceTime(tester);

    final held = await tester.createGesture();
    await held.down(const Offset(392, 400), timeStamp: now());
    for (var i = 0; i < 5; i++) {
      await tester.pump(glassPumpStep);
      await held.moveBy(const Offset(-20, 0), timeStamp: now());
    }
    await tester.pump(glassPumpStep);
    expect(find.text('Home'), findsOneWidget);
    expect(_x(tester, 'Next'), lessThan(201 - 60));
    for (var i = 0; i < 25; i++) {
      await tester.pump(glassPumpStep);
      await held.moveBy(Offset.zero, timeStamp: now());
    }
    await held.up(timeStamp: now());
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);

    await _swipe(tester, now, const Offset(200, 400), const Offset(150, 0));
    await tester.settleMotion();
    expect(_x(tester, 'Next'), 201);
    await _swipe(tester, now, const Offset(200, 400), const Offset(-150, 30));
    await tester.settleMotion();
    expect(find.text('Next'), findsNothing);
    expect(_x(tester, 'Home'), 201);
  });

  group('on a page that scrolls', () {
    final key = GlobalKey();

    // Pushes a scrolling page holding [control] and pins the clocks to the
    // test's once it stands.
    Future<Duration Function()> push(
      WidgetTester tester,
      Widget control, {
      double inset = 40,
      ScrollController? scroll,
    }) async {
      iPhoneWithoutSafeArea.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(navigator));
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => _scrolling(
              KeyedSubtree(key: key, child: control),
              inset: inset,
              scroll: scroll,
            ),
          ),
        ),
      );
      await tester.settleMotion();
      return pinDeviceTime(tester);
    }

    Widget holding(_Tracking control, ValueNotifier<Object?> value) =>
        ValueListenableBuilder<Object?>(
          valueListenable: value,
          builder: (context, current, _) =>
              control.build(current, (next) => value.value = next),
        );

    for (final control in _tracking) {
      for (final step in [20, 5]) {
        testWidgets('a ${control.name} keeps a quick rightward drag that '
            'starts on it, in $step point moves, and the page stays', (
          tester,
        ) async {
          final value = ValueNotifier<Object?>(control.initial);
          addTearDown(value.dispose);
          final now = await push(tester, holding(control, value));
          final box = tester.getRect(find.byKey(key));
          final travel = control.travel(box);
          await _swipe(
            tester,
            now,
            control.grab(box),
            Offset(travel, 0),
            steps: (travel / step).ceil(),
          );
          await tester.settleMotion();
          expect(find.text('Home'), findsNothing);
          expect(value.value, control.dragged);
        });
      }
    }

    testWidgets('a slider keeps a drag whose first move passes both its '
        "own pan's and the content swipe's hysteresis", (tester) async {
      final value = ValueNotifier<Object?>(0.5);
      addTearDown(value.dispose);
      final now = await push(tester, holding(_tracking.first, value));
      final thumb = tester.getCenter(find.byKey(key));
      final gesture = await tester.createGesture();
      await gesture.down(thumb, timeStamp: now());
      await tester.pump(glassPumpStep);
      await gesture.moveBy(const Offset(40, 0), timeStamp: now());
      for (var i = 0; i < 8; i++) {
        await tester.pump(glassPumpStep);
        await gesture.moveBy(const Offset(20, 0), timeStamp: now());
      }
      await gesture.up(timeStamp: now());
      await tester.settleMotion();
      expect(find.text('Home'), findsNothing);
      expect(value.value, 1.0);
    });

    testWidgets('a slider thumb in the leading edge strip keeps a drag the '
        'edge swipe would take at 15 points', (tester) async {
      final value = ValueNotifier<Object?>(0.0);
      addTearDown(value.dispose);
      final now = await push(tester, holding(_tracking.first, value), inset: 0);
      final box = tester.getRect(find.byKey(key));
      final thumb = box.centerLeft + const Offset(37 / 2, 0);
      expect(
        thumb.dx,
        lessThan(NavigationPopMotion.edgeWidth(402, phone: true)),
      );
      await _swipe(tester, now, thumb, const Offset(60, 0));
      await tester.settleMotion();
      expect(find.text('Home'), findsNothing);
      expect(value.value! as double, greaterThan(0));
    });

    testWidgets('a vertical drag that starts on a slider thumb scrolls the '
        'page and leaves the value', (tester) async {
      final value = ValueNotifier<Object?>(0.5);
      addTearDown(value.dispose);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final now = await push(
        tester,
        holding(_tracking.first, value),
        scroll: scroll,
      );
      final thumb = tester.getCenter(find.byKey(key));
      await _swipe(tester, now, thumb, const Offset(0, -150));
      await tester.settleMotion();
      expect(scroll.offset, greaterThan(0));
      expect(value.value, 0.5);
      expect(find.text('Home'), findsNothing);
    });

    for (final (from, label) in [
      ('its empty room', null),
      ('a list row', 'Row'),
      ('a button', 'Button'),
    ]) {
      testWidgets('a swipe from $from pops the page', (tester) async {
        final now = await push(
          tester,
          SizedBox(
            width: 320,
            child: Column(
              children: [
                GlassListSection(
                  children: [
                    GlassListRow(title: const Text('Row'), onPressed: () {}),
                  ],
                ),
                GlassButton(onPressed: () {}, child: const Text('Button')),
              ],
            ),
          ),
        );
        final start = label == null
            ? const Offset(200, 700)
            : tester.getCenter(find.text(label));
        await _swipe(tester, now, start, const Offset(150, 0));
        await tester.settleMotion();
        expect(find.text('Home'), findsOneWidget);
      });
    }
  });

  for (final (name, returns) in [
    ('is under a back swipe', false),
    ('returns from a cancelled one', true),
  ]) {
    testWidgets(
      'a page removed while it $name leaves the page below to touch',
      (
        tester,
      ) async {
        final navigator = GlobalKey<NavigatorState>();
        var taps = 0;
        await tester.pumpWidget(
          WidgetsApp(
            navigatorKey: navigator,
            color: const Color(0xFF000000),
            pageRouteBuilder: <T>(settings, builder) =>
                GlassPageRoute<T>(builder: builder, settings: settings),
            builder: (context, child) => GlassTestScope(child: child!),
            home: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const Center(child: Text('Home')),
            ),
          ),
        );
        final route = GlassPageRoute<void>(builder: (_) => _page('Page'));
        unawaited(navigator.currentState!.push(route));
        await tester.settleMotion();
        final finger = await tester.startGesture(const Offset(3, 300));
        Future<void> move(double dx) async {
          for (var i = 0; i < 10; i++) {
            await finger.moveBy(Offset(dx, 0));
            await tester.pump(glassPumpStep);
          }
        }

        await move(12);
        expect(navigator.currentState!.userGestureInProgress, isTrue);
        if (returns) {
          await move(-8);
          await finger.up();
          await tester.pump(glassPumpStep);
          expect(navigator.currentState!.userGestureInProgress, isTrue);
        }
        navigator.currentState!.removeRoute(route);
        await tester.pump();
        if (!returns) await finger.up();
        await tester.settleMotion();
        expect(navigator.currentState!.userGestureInProgress, isFalse);
        await tester.tapAt(const Offset(400, 300));
        expect(taps, 1);
      },
    );
  }
}
