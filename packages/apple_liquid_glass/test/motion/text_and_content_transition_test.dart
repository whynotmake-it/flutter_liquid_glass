import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion/animation/changes.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/described.dart';

void main() {
  testWidgets('MotionText animates TextStyle and FontVariation with zero '
      'widget rebuilds per frame', (tester) async {
    final clock = ManualMotionClock();
    const startStyle = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: Color(0xFF000000),
      fontVariations: [FontVariation('wght', 400)],
    );
    const endStyle = TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w800,
      color: Color(0xFFFF0000),
      fontVariations: [FontVariation('wght', 800)],
    );
    final style = MotionValue<TextStyle>(
      startStyle,
      converter: const TextStyleMotionConverter(
        startStyle,
        variationAxes: ['wght'],
      ),
      clock: clock,
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MotionClockScope(
          clock: clock,
          child: Center(child: MotionText('Hello', style: style)),
        ),
      ),
    );

    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(MotionText),
    );
    expect(paragraph.text.style!.fontSize, 16);

    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    style.animate(
      0,
      endStyle,
      animation: const TimingCurve.linear(duration: 1),
    );
    clock.advanceTo(0.5);
    await tester.pump();

    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isEmpty);
    expect(paragraph.text.style!.fontSize, closeTo(24, 1e-4));
    expect(
      paragraph.text.style!.fontVariations,
      contains(const FontVariation('wght', 600)),
    );
  });

  testWidgets('MotionText under a muted TickerMode keeps its style, and '
      'takes the current one when the same ticker runs again', (tester) async {
    final clock = ManualMotionClock();
    final style = MotionValue<TextStyle>(
      const TextStyle(fontSize: 16),
      converter: const TextStyleMotionConverter(TextStyle(fontSize: 16)),
      clock: clock,
    );
    Widget app({required bool enabled}) => Directionality(
      textDirection: TextDirection.ltr,
      child: MotionClockScope(
        clock: clock,
        child: Center(
          child: TickerMode(
            enabled: enabled,
            child: MotionText('Hello', style: style),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(enabled: false));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(MotionText),
    );
    style.snap(0, const TextStyle(fontSize: 32));
    clock.advanceTo(0.1);
    await tester.pump();
    expect(paragraph.text.style!.fontSize, 16);
    await tester.pumpWidget(app(enabled: true));
    expect(paragraph.text.style!.fontSize, 32);
  });

  testWidgets('MotionText takes what it is not given from the ambient '
      'DefaultTextStyle, and its locale from Localizations', (tester) async {
    final style = ValueNotifier(const TextStyle(fontSize: 16));
    addTearDown(style.dispose);
    Widget app({int? maxLines}) => Localizations(
      locale: const Locale('ja'),
      delegates: const [DefaultWidgetsLocalizations.delegate],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(),
          textAlign: TextAlign.center,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
          child: MotionText('Hello', style: style, maxLines: maxLines),
        ),
      ),
    );
    RenderParagraph paragraph() =>
        tester.renderObject<RenderParagraph>(find.byType(MotionText));

    await tester.pumpWidget(app());
    expect(paragraph().textAlign, TextAlign.center);
    expect(paragraph().softWrap, isFalse);
    expect(paragraph().overflow, TextOverflow.ellipsis);
    expect(paragraph().maxLines, 2);
    expect(paragraph().locale, const Locale('ja'));
    await tester.pumpWidget(app(maxLines: 1));
    expect(paragraph().maxLines, 1);
  });

  testWidgets('MotionContentTransition cross-fades and removes outgoing on '
      'settle without mid-flight rebuilds', (tester) async {
    final clock = ManualMotionClock();
    Widget app(int count, {bool reduceMotion = false}) => Directionality(
      textDirection: TextDirection.ltr,
      child: MotionClockScope(
        clock: clock,
        child: MotionTraitsOverride(
          reduceMotion: reduceMotion,
          child: Center(
            child: MotionContentTransition(
              animation: const TimingCurve.linear(duration: 0.5),
              child: Text('$count', key: ValueKey<int>(count)),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(app(1));
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(app(2));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    // Mid-flight frames should not rebuild widgets.
    clock.advanceTo(0.1);
    await tester.pump();
    clock.advanceTo(0.25);
    await tester.pump();
    expect(rebuilt, isEmpty);

    // At settle, outgoing is removed in a single rebuild.
    debugOnRebuildDirtyWidget = null;
    clock.advanceTo(0.6);
    await tester.pump();
    expect(find.text('1'), findsNothing);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('MotionTransition respects custom alignment pivot', (
    tester,
  ) async {
    final scale = MotionValue<double>(2);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: MotionTransition(
            alignment: Alignment.topLeft,
            scale: scale,
            child: const SizedBox(
              key: ValueKey('box'),
              width: 20,
              height: 20,
            ),
          ),
        ),
      ),
    );
    // Scaling 2x about topLeft keeps topLeft at (0, 0) instead of (-10, -10).
    expect(tester.getTopLeft(find.byKey(const ValueKey('box'))), Offset.zero);
    expect(
      tester.getBottomRight(find.byKey(const ValueKey('box'))),
      const Offset(40, 40),
    );
  });

  testWidgets('MotionContentTransition keeps each child State from arrival '
      'to departure, and the leaving child takes no taps', (tester) async {
    final clock = ManualMotionClock();
    final inits = <String>[];
    final taps = <String>[];
    Widget app(String label, double size) => Directionality(
      textDirection: TextDirection.ltr,
      child: MotionClockScope(
        clock: clock,
        child: Center(
          child: MotionContentTransition(
            animation: const TimingCurve.linear(duration: 0.5),
            child: _Probe(
              label,
              size,
              inits: inits,
              taps: taps,
              key: ValueKey(label),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(app('a', 100));
    await tester.pumpWidget(app('b', 20));
    clock.advanceTo(0.25);
    await tester.pump();
    final corner = tester.getTopLeft(find.byKey(const ValueKey('a')));
    await tester.tapAt(corner + const Offset(5, 5));
    expect(taps, isEmpty);
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('b'))));
    expect(taps, ['b']);

    for (var i = 16; i <= 60; i++) {
      clock.advanceTo(i / 60);
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('a')), findsNothing);
    expect(inits, ['a', 'b']);
  });

  group('MotionContentTransition changes', () {
    late ManualMotionClock clock;
    late List<String> inits;
    setUp(() {
      clock = ManualMotionClock();
      inits = [];
    });

    Widget app(
      String label,
      double width, {
      ContentTransition transition = const ContentTransition.fade(),
      Key? key,
      Widget Function(Widget host) around = _bare,
      Clip clipBehavior = Clip.none,
      MotionAnimation animation = const TimingCurve.linear(duration: 0.5),
    }) => Directionality(
      textDirection: TextDirection.ltr,
      child: MotionClockScope(
        clock: clock,
        child: Center(
          child: around(
            MotionContentTransition(
              transition: transition,
              animation: animation,
              clipBehavior: clipBehavior,
              child: _Probe(
                label,
                width,
                inits: inits,
                taps: const [],
                key: key ?? ValueKey(label),
              ),
            ),
          ),
        ),
      ),
    );

    Size size(WidgetTester tester) =>
        tester.getSize(find.byType(MotionContentTransition));

    Future<void> at(WidgetTester tester, double t) async {
      clock.advanceTo(t);
      await tester.pump();
    }

    testWidgets('under a muted TickerMode a change keeps nothing on the '
        'clock, and plays on when the ticker runs', (tester) async {
      clock = ManualMotionClock();
      Widget muted(String label, {required bool enabled}) => app(
        label,
        20,
        around: (host) => TickerMode(enabled: enabled, child: host),
      );
      await tester.pumpWidget(muted('a', enabled: false));
      await tester.pumpWidget(muted('b', enabled: false));
      await at(tester, 0.1);
      expect(clock.isIdle, isTrue);
      expect(find.byKey(const ValueKey('a')), findsOneWidget);
      await tester.pumpWidget(muted('b', enabled: true));
      expect(clock.isIdle, isFalse);
      await at(tester, 1);
      expect(find.byKey(const ValueKey('a')), findsNothing);
    });

    testWidgets('the size slides from the leaving child to the arriving one', (
      tester,
    ) async {
      await tester.pumpWidget(app('a', 100));
      await tester.pumpWidget(app('b', 20));
      expect(size(tester).width, 100);
      await at(tester, 0.25);
      expect(size(tester).width, closeTo(60, 1e-6));
      await at(tester, 0.6);
      expect(size(tester).width, 20);
      expect(find.byKey(const ValueKey('a')), findsNothing);
    });

    testWidgets('a change during a change keeps the leaving child', (
      tester,
    ) async {
      await tester.pumpWidget(app('a', 100));
      await tester.pumpWidget(app('b', 60));
      await at(tester, 0.1);
      final before = size(tester).width;
      await tester.pumpWidget(app('c', 20));
      expect(size(tester).width, closeTo(before, 1e-6));
      for (final label in ['a', 'b', 'c']) {
        expect(find.byKey(ValueKey(label)), findsOneWidget);
      }
      await at(tester, 0.3);
      expect(find.byKey(const ValueKey('a')), findsOneWidget);
      await at(tester, 1);
      expect(find.byKey(const ValueKey('a')), findsNothing);
      expect(find.byKey(const ValueKey('b')), findsNothing);
      expect(inits, ['a', 'b', 'c']);
      expect(size(tester).width, 20);
    });

    testWidgets('a change on an immediate animation cuts to the arriving '
        'child, the leaving ones gone at once', (tester) async {
      await tester.pumpWidget(app('a', 100));
      await tester.pumpWidget(app('b', 60));
      await at(tester, 0.1);
      await tester.pumpWidget(app('c', 20, animation: Spring.immediate));
      expect(find.byKey(const ValueKey('a')), findsNothing);
      expect(find.byKey(const ValueKey('b')), findsNothing);
      expect(find.byKey(const ValueKey('c')), findsOneWidget);
      expect(size(tester).width, 20);
      expect(inits, ['a', 'b', 'c']);
    });

    testWidgets('a change inside withoutAnimation shows the arriving child '
        'at once, and one inside withSpring runs on its spring, with no '
        'layout host in the tree', (tester) async {
      final label = ValueNotifier('a');
      addTearDown(label.dispose);
      Widget host(MotionAnimation animation) => ValueListenableBuilder(
        valueListenable: label,
        builder: (context, value, _) => app(value, 20, animation: animation),
      );
      await tester.pumpWidget(host(const TimingCurve.linear(duration: 0.5)));
      withoutAnimation(() => label.value = 'b');
      await tester.pump();
      expect(find.byKey(const ValueKey('a')), findsNothing);
      expect(find.byKey(const ValueKey('b')), findsOneWidget);

      await tester.pumpWidget(host(Spring.immediate));
      withSpring(Spring.snappy, () => label.value = 'c');
      await tester.pump();
      expect(find.byKey(const ValueKey('b')), findsOneWidget);
      expect(find.byKey(const ValueKey('c')), findsOneWidget);
    });

    testWidgets('changes in quick succession keep few children', (
      tester,
    ) async {
      await tester.pumpWidget(app('0', 10));
      for (var i = 1; i <= 12; i++) {
        await tester.pumpWidget(app('$i', 10.0 + i));
        await at(tester, i / 120);
      }
      expect(
        find.byType(_Probe).evaluate().length,
        lessThanOrEqualTo(1 + MotionChanges.maxChanges),
      );
    });

    testWidgets('clipBehavior clips a child larger than the size', (
      tester,
    ) async {
      Iterable<ClipRectLayer> clips() =>
          tester.layers.whereType<ClipRectLayer>();
      await tester.pumpWidget(app('a', 100));
      await tester.pumpWidget(app('b', 20));
      await at(tester, 0.25);
      expect(clips(), isEmpty);

      await tester.pumpWidget(app('c', 100, clipBehavior: Clip.hardEdge));
      await at(tester, 2);
      await tester.pumpWidget(app('d', 20, clipBehavior: Clip.hardEdge));
      await at(tester, 2.25);
      final clip = clips().single;
      expect(clip.clipRect!.size, size(tester));
      await at(tester, 3);
      expect(clips(), isEmpty);
    });

    testWidgets('the size slides under a parent that measures it', (
      tester,
    ) async {
      Widget measured(Widget host) => IntrinsicWidth(
        child: SizedBox(height: 50, child: host),
      );
      await tester.pumpWidget(app('a', 100, around: measured));
      await tester.pumpWidget(app('b', 20, around: measured));
      await at(tester, 0.25);
      expect(size(tester).width, closeTo(60, 1e-6));
      await at(tester, 0.6);
      expect(size(tester).width, 20);
    });

    testWidgets('a child that comes back arrives anew beside the leaving one', (
      tester,
    ) async {
      await tester.pumpWidget(app('a', 40));
      await tester.pumpWidget(app('b', 40));
      await at(tester, 0.1);
      await tester.pumpWidget(app('a', 40));
      expect(find.byKey(const ValueKey('a')), findsNWidgets(2));
      await at(tester, 1);
      expect(find.byKey(const ValueKey('a')), findsOneWidget);
      expect(inits, ['a', 'b', 'a']);
    });

    testWidgets('a child with a GlobalKey that comes back keeps its State', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(app('a', 40, key: key));
      await tester.pumpWidget(app('b', 40));
      await at(tester, 0.1);
      await tester.pumpWidget(app('a', 40, key: key));
      expect(tester.takeException(), isNull);
      expect(find.byKey(key), findsOneWidget);
      await at(tester, 1);
      expect(inits, ['a', 'b']);
    });

    testWidgets('a baseline row measures it without laying it out', (
      tester,
    ) async {
      const style = TextStyle(fontSize: 20);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MotionClockScope(
            clock: clock,
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('x', style: TextStyle(fontSize: 40)),
                  MotionContentTransition(child: Text('y', style: style)),
                ],
              ),
            ),
          ),
        ),
      );
      final row = tester.renderObject<RenderBox>(find.byType(Row));
      expect(row.getDryLayout(const BoxConstraints()), row.size);
      final host = tester.renderObject<RenderBox>(
        find.byType(MotionContentTransition).first,
      );
      final text = tester.renderObject<RenderBox>(find.text('y'));
      const baseline = TextBaseline.alphabetic;
      final dry = host.getDryBaseline(host.constraints, baseline);
      expect(dry, isNotNull);
      expect(dry, text.getDryBaseline(host.constraints, baseline));
    });

    testWidgets('a transition of its own poses the content', (tester) async {
      await tester.pumpWidget(app('a', 40, transition: const _Turn()));
      await tester.pumpWidget(app('b', 40, transition: const _Turn()));
      await at(tester, 0.25);
      expect(
        tester.layers.whereType<MotionTransitionLayer>().where(
          (layer) =>
              layer.total !=
              Matrix4.translationValues(layer.offset.dx, layer.offset.dy, 0),
        ),
        hasLength(2),
      );
    });
  });

  testWidgets('MotionContentTransition and MotionText describe what they '
      'are given', (tester) async {
    expect(
      described(
        const MotionContentTransition(
          hitPolicy: MotionHitPolicy.none,
          semanticsPolicy: MotionSemanticsPolicy.everyFrame,
          child: SizedBox(),
        ),
      ),
      containsAll(['hitPolicy: none', 'semanticsPolicy: everyFrame']),
    );
    expect(
      described(const MotionContentTransition(child: SizedBox())),
      isNot(contains(startsWith('hitPolicy'))),
    );
    final style = ValueNotifier(const TextStyle());
    addTearDown(style.dispose);
    expect(
      described(
        MotionText(
          'a',
          style: style,
          maxLines: 2,
          locale: const Locale('ja'),
          semanticsLabel: 'A',
        ),
      ),
      containsAll(['maxLines: 2', 'locale: ja', 'semanticsLabel: "A"']),
    );
  });

  testWidgets('debugDrawnClocks answers the clock that moves each child of '
      'a content transition while it changes, and nothing at rest', (
    tester,
  ) async {
    final clock = ManualMotionClock();
    Widget app(int count) => Directionality(
      textDirection: TextDirection.ltr,
      child: MotionClockScope(
        clock: clock,
        child: Center(
          child: MotionContentTransition(
            animation: const TimingCurve.linear(duration: 0.5),
            child: Text('$count', key: ValueKey<int>(count)),
          ),
        ),
      ),
    );
    List<MotionClock> drawnClocks(String text) {
      final host = tester.renderObject(find.byType(MotionContentTransition));
      RenderObject? box = tester.renderObject(find.text(text));
      while (box != null && !identical(box, host)) {
        final heard = debugDrawnClocks(box);
        if (heard.isNotEmpty) return [...heard];
        box = box.parent;
      }
      return const [];
    }

    await tester.pumpWidget(app(1));
    expect(drawnClocks('1'), isEmpty);
    await tester.pumpWidget(app(2));
    clock.advanceTo(0.25);
    await tester.pump();
    expect(drawnClocks('1'), [same(clock)]);
    expect(drawnClocks('2'), [same(clock)]);
    clock.advanceTo(0.6);
    await tester.pump();
    expect(drawnClocks('2'), isEmpty);
  });

  testWidgets('a delayed withSpring changes the content once its delay has '
      'passed', (tester) async {
    final width = ValueNotifier<double>(100);
    addTearDown(width.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder<double>(
            valueListenable: width,
            builder: (context, value, _) => MotionContentTransition(
              animation: Spring.smooth,
              child: SizedBox(
                key: ValueKey(value),
                width: value,
                height: 10,
              ),
            ),
          ),
        ),
      ),
    );
    double shown() =>
        tester.getSize(find.byType(MotionContentTransition)).width;
    withSpring(Spring.smooth, () => width.value = 20, delay: 0.1);
    await tester.pump();
    expect(shown(), 100);
    await tester.pump(const Duration(milliseconds: 80));
    expect(shown(), 100);
    await tester.pump(const Duration(milliseconds: 64));
    expect(shown(), inExclusiveRange(20, 100));
    await tester.pumpAndSettle();
    expect(shown(), 20);
  });
}

class const _Probe(
  final String label,
  final double size, {
  required final List<String> inits,
  required final List<String> taps,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState() extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.inits.add(widget.label);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => widget.taps.add(widget.label),
    child: SizedBox.square(dimension: widget.size),
  );
}

class const _Turn() extends ContentTransition {
  @override
  MotionPose poseAt(double progress, {required bool incoming}) =>
      MotionPose(rotation: (incoming ? 1 - progress : -progress) * 0.5);
}

Widget _bare(Widget host) => host;
