import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart' show RefreshMotion;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paint_probe.dart';
import 'support/refresh.dart';
import 'support/windows.dart';

Widget _app(Widget control, {Widget? below}) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          control,
          ?below,
          SliverList.builder(
            itemCount: 40,
            itemBuilder: (context, i) => SizedBox(
              key: ValueKey(i),
              height: 44,
              child: Text('Row $i'),
            ),
          ),
        ],
      ),
    ),
  ),
);

ScrollPosition _position(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position;

RenderSliver _sliver(WidgetTester tester) => tester.renderObject<RenderSliver>(
  find.byType(RawGlassSliverRefreshControl, skipOffstage: false),
);

// The angle of the first tick the control draws.
double _tickAngle(WidgetTester tester) {
  double? angle;
  expect(
    find
        .descendant(
          of: find.byType(GlassSliverRefreshControl),
          matching: find.byType(CustomPaint),
        )
        .first,
    paints..something((method, arguments) {
      if (method != #rotate) return false;
      angle = arguments.first! as double;
      return true;
    }),
  );
  return angle!;
}

void main() {
  late GlassRefreshController controller;
  late List<SchedulerPhase> heard;

  setUp(() {
    controller = GlassRefreshController();
    heard = [];
    controller.addListener(
      () => heard.add(SchedulerBinding.instance.schedulerPhase),
    );
  });

  tearDown(() => controller.dispose());

  testWidgets('beginRefreshing holds the control and spins it above what '
      'shows: the content does not move and onRefresh does not run', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    var refreshes = 0;
    await tester.pumpWidget(
      _app(
        GlassSliverRefreshControl(
          controller: controller,
          onRefresh: () async => refreshes++,
        ),
      ),
    );
    expect(firstRowTop(tester), 62);
    controller.beginRefreshing();
    expect(controller.isRefreshing, isTrue);
    expect(heard, hasLength(1));
    await tester.pump();
    expect(_sliver(tester).geometry!.scrollExtent, 62 + 60);
    expect(_position(tester).pixels, 60);
    expect(firstRowTop(tester), 62);
    expect(find.byType(GlassSliverRefreshControl), isNot(paints..rrect()));
    await tester.pumpMotionFrames(90);
    expect(firstRowTop(tester), 62);
    expect(refreshes, 0);

    _position(tester).jumpTo(0);
    await tester.pump();
    expect(firstRowTop(tester), 62 + 60);
    await tester.pumpMotionFrames(2);
    final angle = _tickAngle(tester);
    await tester.pump(const Duration(milliseconds: 125));
    expect(_tickAngle(tester), isNot(moreOrLessEquals(angle)));
    expect(refreshes, 0);
    expect(heard, hasLength(1));
  });

  for (final (name, control) in [
    (
      'the ticks of iOS',
      () => GlassSliverRefreshControl(controller: controller),
    ),
    (
      "an app's own look",
      () => RawGlassSliverRefreshControl(
        extent: 60,
        controller: controller,
        builder: (context, details) => CustomPaint(
          painter: _Repaints(details.spin),
          size: const Size(20, 60),
        ),
      ),
    ),
  ]) {
    testWidgets('refreshing above what shows, $name ask for no frames, and '
        'an end there gives the height back', (tester) async {
      iPhoneWithoutSafeArea.apply(tester);
      await tester.pumpWidget(_app(control()));
      controller.beginRefreshing();
      await tester.expectFramesRest();
      expect(_sliver(tester).geometry!.scrollExtent, 62 + 60);

      _position(tester).jumpTo(0);
      await tester.pump();
      await expectLater(
        tester.expectFramesRest(within: const Duration(seconds: 3)),
        throwsA(isA<TestFailure>()),
        reason: 'it spins again where it shows',
      );

      _position(tester).jumpTo(500);
      await tester.expectFramesRest();
      controller.endRefreshing();
      await tester.expectFramesRest();
      expect(_sliver(tester).geometry!.scrollExtent, 62);
    });
  }

  testWidgets('spinning asks for the frames of its steps alone and leaves the '
      'list as it was painted', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    var painted = 0;
    await tester.pumpWidget(
      _app(
        GlassSliverRefreshControl(controller: controller),
        below: SliverToBoxAdapter(
          child: CustomPaint(
            painter: PaintProbe(() => painted++),
            size: const Size.fromHeight(10),
          ),
        ),
      ),
    );
    controller.beginRefreshing();
    await tester.pump();
    _position(tester).jumpTo(0);
    await tester.pumpMotionFrames(180);
    painted = 0;
    var frames = 0;
    for (var i = 0; i < 60; i++) {
      await tester.binding.delayed(glassPumpStep);
      if (!tester.binding.hasScheduledFrame) continue;
      frames++;
      await tester.pump();
    }
    expect(painted, 0);
    expect(
      frames,
      inInclusiveRange(RefreshMotion.steps - 1, 2 * RefreshMotion.steps),
    );
  });

  testWidgets('endRefreshing stops the refresh at once and runs the '
      'measured end: the content goes back over the control in 0.33 s', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(GlassSliverRefreshControl(controller: controller)),
    );
    controller.beginRefreshing();
    await tester.pump();
    _position(tester).jumpTo(0);
    await tester.pumpMotionFrames(10);
    expect(firstRowTop(tester), 62 + 60);

    controller.endRefreshing();
    expect(controller.isRefreshing, isFalse);
    expect(heard, hasLength(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 165));
    expect(firstRowTop(tester), inExclusiveRange(62, 122));
    await tester.pumpMotionFrames(30);
    expect(firstRowTop(tester), 62);
    expect(_position(tester).pixels, 0);
    expect(_sliver(tester).geometry!.scrollExtent, 62);
    expect(find.byType(GlassSliverRefreshControl), isNot(paints..rrect()));
  });

  testWidgets('a pull tells the controller once, after the frame, and the '
      'end of onRefresh tells it again', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    final done = Completer<void>();
    await tester.pumpWidget(
      _app(
        GlassSliverRefreshControl(
          controller: controller,
          onRefresh: () => done.future,
        ),
      ),
    );
    expect(controller.isRefreshing, isFalse);
    final gesture = await pullRefresh(tester, 700);
    expect(controller.isRefreshing, isTrue);
    expect(heard, [SchedulerPhase.idle]);
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(heard, hasLength(1));

    done.complete();
    await tester.pump();
    expect(controller.isRefreshing, isFalse);
    expect(heard, [SchedulerPhase.idle, SchedulerPhase.idle]);
    await tester.pumpMotionFrames(30);
    expect(firstRowTop(tester), 62);
  });

  testWidgets('a pull with a controller and no onRefresh holds until the '
      'controller ends it', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(GlassSliverRefreshControl(controller: controller)),
    );
    final gesture = await pullRefresh(tester, 700);
    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(controller.isRefreshing, isTrue);
    expect(firstRowTop(tester), moreOrLessEquals(62 + 60, epsilon: 0.5));
    await tester.pumpMotionFrames(180);
    expect(controller.isRefreshing, isTrue);
    expect(firstRowTop(tester), moreOrLessEquals(62 + 60, epsilon: 0.5));

    controller.endRefreshing();
    await tester.pumpMotionFrames(30);
    expect(controller.isRefreshing, isFalse);
    expect(firstRowTop(tester), 62);
  });

  testWidgets('the core draws what its builder returns and builds it as the '
      'control starts refreshing, not in every frame of the spin', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    var builds = 0;
    late GlassRefreshDetails details;
    await tester.pumpWidget(
      _app(
        RawGlassSliverRefreshControl(
          extent: 60,
          controller: controller,
          builder: (context, given) {
            builds++;
            details = given;
            return const Center(child: Text('Fetching'));
          },
        ),
      ),
    );
    expect(builds, 1);
    expect(details.refreshing, isFalse);
    expect(details.reveal.value, 0);

    controller.beginRefreshing();
    await tester.pump();
    _position(tester).jumpTo(0);
    await tester.pump();
    expect(builds, 2);
    expect(details.refreshing, isTrue);
    expect(details.reveal.value, 1);
    expect(details.spin.value.spinning, isTrue);
    expect(
      find.byType(RawGlassSliverRefreshControl),
      paints..paragraph(),
      reason: "the builder's text shows under the inset",
    );
    expect(find.text('Fetching'), findsOneWidget);

    var spun = 0;
    void spin() => spun++;
    details.spin.addListener(spin);
    final turns = details.spin.value.turns;
    await tester.pumpMotionFrames(30);
    details.spin.removeListener(spin);
    expect(spun, greaterThan(4));
    expect(details.spin.value.turns, greaterThan(turns));
    expect(builds, 2);
  });

  testWidgets('an end while the finger still holds the pull leaves the '
      'spinner spinning until the control hides after the release', (
    tester,
  ) async {
    iPhoneWithoutSafeArea.apply(tester);
    late GlassRefreshDetails details;
    await tester.pumpWidget(
      _app(
        RawGlassSliverRefreshControl(
          extent: 60,
          controller: controller,
          builder: (context, given) {
            details = given;
            return const SizedBox();
          },
        ),
      ),
    );
    final gesture = await pullRefresh(tester, 700);
    expect(controller.isRefreshing, isTrue);
    void drawn() {}
    details.spin.addListener(drawn);
    addTearDown(() => details.spin.removeListener(drawn));
    controller.endRefreshing();
    await tester.pumpMotionFrames(30);
    final turns = details.spin.value.turns;
    await tester.pumpMotionFrames(30);
    expect(details.spin.value.spinning, isTrue);
    expect(details.spin.value.turns, greaterThan(turns + 0.25));

    await gesture.up();
    await tester.pumpMotionFrames(90);
    expect(details.spin.value.spinning, isFalse);
    expect(details.reveal.value, 0);
    expect(firstRowTop(tester), 62);

    final again = await pullRefresh(tester, 100);
    expect(
      details.spin.value.turns,
      0,
      reason: "the next pull reveals the ticks from 12 o'clock",
    );
    await again.up();
    await tester.pumpMotionFrames(60);
  });

  testWidgets('a listener that begins a refresh as it hears the end keeps '
      'the control held: the end scroll gives back no height', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      _app(GlassSliverRefreshControl(controller: controller)),
    );
    controller.beginRefreshing();
    await tester.pump();
    _position(tester).jumpTo(0);
    await tester.pumpMotionFrames(10);
    var again = true;
    controller.addListener(() {
      if (controller.isRefreshing || !again) return;
      again = false;
      controller.beginRefreshing();
    });
    controller.endRefreshing();
    await tester.pumpMotionFrames(40);
    expect(controller.isRefreshing, isTrue);
    expect(_sliver(tester).geometry!.scrollExtent, 62 + 60);
    expect(firstRowTop(tester), 62);

    controller.endRefreshing();
    await tester.pumpMotionFrames(30);
    expect(_sliver(tester).geometry!.scrollExtent, 62);
    expect(firstRowTop(tester), 62);
  });

  testWidgets('a control taken out of the tree lets go of its controller '
      'at once', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    var shown = true;
    late StateSetter setShown;
    final read = <bool>[];
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          setShown = setState;
          return Column(
            children: [
              Expanded(
                child: _app(
                  shown
                      ? GlassSliverRefreshControl(controller: controller)
                      : const SliverToBoxAdapter(),
                ),
              ),
              Builder(
                builder: (context) {
                  read.add(controller.isRefreshing);
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
    controller.beginRefreshing();
    await tester.pump();
    setShown(() => shown = false);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(read.last, isFalse);
    controller.beginRefreshing();
    expect(controller.isRefreshing, isFalse);
  });

  testWidgets("a style's color draws the ticks while pulled and while "
      'refreshing', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    const red = Color(0xFFFF0000);
    await tester.pumpWidget(
      _app(
        GlassSliverRefreshControl(
          controller: controller,
          style: const GlassRefreshControlStyle(color: red),
        ),
      ),
    );
    bool redTicks() {
      var seen = false;
      expect(
        find
            .descendant(
              of: find.byType(GlassSliverRefreshControl),
              matching: find.byType(CustomPaint),
            )
            .first,
        paints..something((method, arguments) {
          if (method != #drawRRect) return false;
          final color = (arguments[1]! as Paint).color;
          seen = color.r == 1 && color.g == 0 && color.b == 0;
          return true;
        }),
      );
      return seen;
    }

    final gesture = await pullRefresh(tester, 60);
    expect(redTicks(), isTrue);
    await gesture.up();
    await tester.pumpMotionFrames(90);
    controller.beginRefreshing();
    await tester.pump();
    _position(tester).jumpTo(0);
    await tester.pumpMotionFrames(10);
    expect(redTicks(), isTrue);
  });

  test('a control with neither onRefresh nor a controller asserts', () {
    expect(
      () => RawGlassSliverRefreshControl(
        extent: 60,
        builder: (context, details) => const SizedBox(),
      ),
      throwsAssertionError,
    );
  });
}

class _Repaints(Listenable repaint) extends CustomPainter {
  this : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(_Repaints oldDelegate) => false;
}
