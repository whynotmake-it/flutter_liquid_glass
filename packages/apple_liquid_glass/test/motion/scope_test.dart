import 'dart:math';

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';
import 'fixtures/frames.dart';

const _spring = Spring.response(0.4, dampingRatio: 0.6);

final class _Card({super.clock}) extends Motion {
  late final x = own(MotionValue<double>(0, spring: _spring));
  late final fade = own(
    MotionValue<double>(
      0,
      spring: const Spring.response(0.3),
      converter: MotionConverter.opacity,
    ),
  );

  void show(double t) {
    x.retarget(t, 100);
    at(t + 0.1, (t) => fade.retarget(t, 1), slot: #fade);
  }
}

void main() {
  test('Prefer Cross-Fade counts only with Reduce Motion and, unset, is on '
      'under it; traits that read the same are equal', () {
    expect(const MotionTraits().prefersCrossFade, isFalse);
    expect(const MotionTraits(reduceMotion: true).prefersCrossFade, isTrue);
    expect(
      const MotionTraits(
        reduceMotion: true,
        prefersCrossFade: false,
      ).prefersCrossFade,
      isFalse,
    );
    expect(
      const MotionTraits(prefersCrossFade: true).prefersCrossFade,
      isFalse,
    );
    expect(
      const MotionTraits(reduceMotion: true),
      const MotionTraits(reduceMotion: true, prefersCrossFade: true),
    );
    expect(const MotionTraits(prefersCrossFade: true), const MotionTraits());
    expect(
      const MotionTraits(
        reduceMotion: true,
        prefersCrossFade: false,
      ).copyWith(reduceMotion: false).copyWith(reduceMotion: true),
      const MotionTraits(reduceMotion: true),
    );
    expect(
      const MotionTraits(
        reduceMotion: true,
        prefersCrossFade: false,
      ).copyWith(reduceMotion: true),
      const MotionTraits(reduceMotion: true, prefersCrossFade: false),
    );
  });

  testWidgets('a reported cross-fade setting reaches an override that leaves '
      'it unset; a nested report of nothing keeps it, an override that sets '
      'it keeps its own', (tester) async {
    late MotionTraits seen;
    Widget probe() => Builder(
      builder: (context) {
        seen = MotionTraitsOverride.of(context);
        return const SizedBox();
      },
    );
    await tester.pumpWidget(
      MotionPlatformTraits(
        prefersCrossFade: false,
        child: MotionTraitsOverride(
          reduceMotion: true,
          child: MotionPlatformTraits(child: probe()),
        ),
      ),
    );
    expect(seen.reduceMotion, isTrue);
    expect(seen.prefersCrossFade, isFalse);
    await tester.pumpWidget(
      MotionPlatformTraits(
        prefersCrossFade: false,
        child: MotionTraitsOverride(
          reduceMotion: true,
          prefersCrossFade: true,
          child: probe(),
        ),
      ),
    );
    expect(seen.prefersCrossFade, isTrue);
  });

  testWidgets("an override keeps the enclosing override's preference where "
      "it leaves one unset, and the platform's where none sets it", (
    tester,
  ) async {
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    MotionTraits.debugPlatformOverride = const MotionTraits(
      reduceMotion: true,
      prefersCrossFade: false,
    );
    late MotionTraits seen;
    Widget probe() => Builder(
      builder: (context) {
        seen = MotionTraitsOverride.of(context);
        return const SizedBox();
      },
    );
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: false,
        child: MotionTraitsOverride(prefersCrossFade: true, child: probe()),
      ),
    );
    expect(seen, const MotionTraits());
    await tester.pumpWidget(
      MotionTraitsOverride(
        prefersCrossFade: true,
        child: MotionTraitsOverride(reduceMotion: true, child: probe()),
      ),
    );
    expect(seen, const MotionTraits(reduceMotion: true));
    await tester.pumpWidget(MotionTraitsOverride(child: probe()));
    expect(
      seen,
      const MotionTraits(reduceMotion: true, prefersCrossFade: false),
    );
  });

  testWidgets('a captured override carries every nested override and follows '
      'the ones its destination sees as they change', (tester) async {
    late BuildContext destination;
    late BuildContext presenter;
    CapturedThemes? captured;
    late MotionTraits seen;
    final probe = Builder(
      builder: (context) {
        seen = MotionTraitsOverride.of(context);
        return const SizedBox();
      },
    );
    Widget app({required bool crossFade}) => MotionTraitsOverride(
      prefersCrossFade: crossFade,
      child: Builder(
        builder: (context) {
          destination = context;
          return Column(
            children: [
              MotionTraitsOverride(
                reduceMotion: true,
                child: MotionTraitsOverride(
                  child: Builder(
                    builder: (context) {
                      presenter = context;
                      return const SizedBox();
                    },
                  ),
                ),
              ),
              ?captured?.wrap(probe),
            ],
          );
        },
      ),
    );
    await tester.pumpWidget(app(crossFade: false));
    captured = InheritedTheme.capture(from: presenter, to: destination);
    await tester.pumpWidget(app(crossFade: false));
    expect(
      seen,
      const MotionTraits(reduceMotion: true, prefersCrossFade: false),
    );
    await tester.pumpWidget(app(crossFade: true));
    expect(seen, const MotionTraits(reduceMotion: true));
  });

  testWidgets('a platform report never takes back MediaQuery '
      'disableAnimations', (tester) async {
    late MotionTraits seen;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MotionPlatformTraits(
          child: Builder(
            builder: (context) {
              seen = MotionTraitsOverride.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen.reduceMotion, isTrue);
  });

  testWidgets('a motion under a platform report follows a change of the '
      "person's Reduce Motion while it is shown", (tester) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final card = _Card();
    await tester.pumpWidget(
      MotionPlatformTraits(
        child: MotionScope(motion: card, child: const SizedBox()),
      ),
    );
    expect(card.traits.reduceMotion, isFalse);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await tester.pump();
    expect(card.traits, const MotionTraits(reduceMotion: true));
  });

  testWidgets('disabled animations count as Reduce Motion', (tester) async {
    addTearDown(() => MotionTraits.debugPlatformOverride = null);
    MotionTraits.debugPlatformOverride = const MotionTraits();
    late MotionTraits traits;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            traits = MotionTraitsOverride.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(traits, const MotionTraits(reduceMotion: true));
  });

  group('MotionClock.input', () {
    test('the ambient time inside is the stamp; inputs commit in arrival '
        'order', () {
      final clock = ManualMotionClock(start: 1);
      final seen = <double>[];
      clock.input(0.98, () => seen.add(clock.now));
      clock.input(0.97, () => seen.add(clock.now));
      seen.add(clock.now);
      expect(seen, [0.98, 0.98, 1]);
    });

    test('withSpring inside an input starts at the stamp', () {
      final clock = ManualMotionClock(start: 1);
      final value = MotionValue<double>(0, clock: clock);
      final reference = MotionValue<double>(0);
      clock.input(0.98, () => withSpring(_spring, () => value.target = 10));
      reference.retarget(0.98, 10, spring: _spring);
      expect(value.valueAt(1.2), reference.valueAt(1.2));
    });
  });

  group('Motion on the clock', () {
    test('a selection steps the root while it moves and drops it at rest', () {
      final clock = ManualMotionClock();
      final card = _Card(clock: clock);
      final x = card.select((m) => m.x.valueAt(m.now));
      final heard = <double>[];
      x.addListener(() => heard.add(x.value));
      card.show(0);
      clock.advanceTo(clock.frameTime + 1 / 120);
      expect(heard.single, card.x.valueAt(1 / 120));
      for (var i = 0; i < 400; i++) {
        clock.advanceTo(clock.frameTime + 1 / 120);
      }
      expect(card.isSettled, isTrue);
      expect(heard.last, 100);
      final frames = heard.length;
      clock.advanceTo(clock.frameTime + 1);
      expect(heard.length, frames);
      expect(card.fade.valueAt(card.now), 1);
    });

    test('a selection is heard only when its value changes', () {
      final clock = ManualMotionClock();
      final card = _Card(clock: clock);
      final moving = card.select((m) => m.x.valueAt(m.now) > 50);
      var heard = 0;
      moving.addListener(() => heard++);
      card.show(0);
      for (var i = 0; i < 200; i++) {
        clock.advanceTo(clock.frameTime + 1 / 120);
      }
      expect(heard, 1);
      expect(moving.value, isTrue);
    });

    test('a read right after a command answers it before the frame '
        'publishes it', () {
      final clock = ManualMotionClock();
      final card = _Card(clock: clock);
      final x = card.select((m) => m.x.target);
      final heard = <double>[];
      x.addListener(() => heard.add(x.value));
      card.show(0);
      expect(x.value, 100);
      expect(heard, isEmpty);
      clock.advanceTo(clock.frameTime + 1 / 120);
      expect(heard, [100]);
    });

    test('reads are the same whatever frames ran (E1)', () {
      final random = Random(3);
      final reads = <List<double>>[];
      for (final rate in [60.0, 120.0, 47.0]) {
        final clock = ManualMotionClock(frameRate: rate);
        final card = _Card(clock: clock);
        final selection = card.select((m) => m.x.valueAt(m.now));
        selection.addListener(() {});
        card.show(0);
        while (clock.now < 2) {
          clock.advanceTo(
            clock.frameTime + 1 / rate * (0.5 + random.nextDouble()),
          );
        }
        reads.add([
          for (final t in [0.0, 0.05, 0.13, 0.4, 0.9, 1.5]) card.x.valueAt(t),
          for (final t in [0.1, 0.2, 0.5]) card.fade.valueAt(t),
        ]);
      }
      expect(reads[1], reads[0]);
      expect(reads[2], reads[0]);
    });
  });

  group('MotionScope', () {
    testWidgets('holds the motion on the clock and resumes exactly after a '
        'muted TickerMode', (tester) async {
      final card = _Card();
      final twin = _Card();
      Widget scope({required bool enabled}) => TickerMode(
        enabled: enabled,
        child: MotionScope(motion: card, child: const SizedBox()),
      );
      await tester.pumpWidget(scope(enabled: true));
      final start = MotionClock.instance.now;
      card.show(start);
      twin.show(start);
      await tester.pump(const Duration(milliseconds: 50));
      expect(card.now, greaterThan(start));
      await tester.pumpWidget(scope(enabled: false));
      final muted = card.now;
      await tester.pump(const Duration(milliseconds: 200));
      expect(card.now, muted);
      await tester.pumpWidget(scope(enabled: true));
      await tester.pump(frame);
      final t = card.now;
      expect(t, greaterThan(muted));
      twin.advance(t);
      expect(card.x.valueAt(t), twin.x.valueAt(t));
      expect(card.fade.valueAt(t), twin.fade.valueAt(t));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a muted TickerMode stops it though a painter hears it, and '
        'the painter still hears a command', (tester) async {
      final card = _Card();
      final x = card.select((card) => card.x.value);
      final heard = <double>[];
      void hear() => heard.add(x.value);
      x.addListener(hear);
      addTearDown(() => x.removeListener(hear));
      Widget scope({required bool enabled, Key? key}) => TickerMode(
        key: key,
        enabled: enabled,
        child: MotionScope(motion: card, child: const SizedBox()),
      );
      await tester.pumpWidget(scope(enabled: false));
      card.show(MotionClock.instance.now);
      await tester.pump(frame);
      heard.clear();
      final muted = card.now;
      await tester.pump(const Duration(milliseconds: 100));
      expect(card.now, muted);
      expect(heard, isEmpty);
      expect(tester.binding.hasScheduledFrame, isFalse);

      card.x.snap(card.now, 7);
      await tester.pump(frame);
      expect(heard, [7]);

      await tester.pumpWidget(scope(enabled: true));
      await tester.pump(frame);
      expect(card.now, greaterThan(muted));

      await tester.pumpWidget(
        Column(
          children: [
            scope(enabled: true, key: const ValueKey('shown')),
            scope(enabled: false, key: const ValueKey('hidden')),
          ],
        ),
      );
      final shown = card.now;
      card.show(MotionClock.instance.now);
      await tester.pump(const Duration(milliseconds: 100));
      expect(card.now, greaterThan(shown), reason: 'a scope still holds it');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('gives the motion the traits of its place', (tester) async {
      final card = _Card();
      await tester.pumpWidget(
        MotionTraitsOverride(
          reduceMotion: true,
          child: MotionScope(motion: card, child: const SizedBox()),
        ),
      );
      expect(card.traits.reduceMotion, isTrue);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('MotionClockScope', () {
    testWidgets('gives its clock to the states below, from initState on, '
        'and the binding clock without a scope', (tester) async {
      final clock = ManualMotionClock(start: 3);
      final read = <MotionClock>[];
      await tester.pumpWidget(
        MotionClockScope(
          clock: clock,
          child: _ClockReader(read.add),
        ),
      );
      expect(read, [clock]);
      expect(read.single.now, 3);
      read.clear();
      await tester.pumpWidget(_ClockReader(read.add));
      expect(read, [MotionClock.instance]);
    });
  });

  testWidgets('the scopes describe what they give', (tester) async {
    final clock = ManualMotionClock();
    final card = _Card();
    expect(described(MotionScope(motion: card, child: const SizedBox())), [
      'motion: $card',
    ]);
    expect(
      described(MotionClockScope(clock: clock, child: const SizedBox())),
      ['clock: $clock'],
    );
    expect(
      described(
        const MotionTraitsOverride(reduceMotion: true, child: SizedBox()),
      ),
      ['reduceMotion: true'],
    );
    expect(
      described(const MotionPlatformTraits(child: SizedBox())),
      isEmpty,
    );
    expect(
      described(
        const MotionPlatformTraits(prefersCrossFade: true, child: SizedBox()),
      ),
      ['prefersCrossFade: true'],
    );
  });
}

class const _ClockReader(final ValueChanged<MotionClock> onClock)
    extends StatefulWidget {
  @override
  State<_ClockReader> createState() => _ClockReaderState();
}

class _ClockReaderState() extends State<_ClockReader> {
  @override
  void initState() {
    super.initState();
    widget.onClock(MotionClockScope.of(context));
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
