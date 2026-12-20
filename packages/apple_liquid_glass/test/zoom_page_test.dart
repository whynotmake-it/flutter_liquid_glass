import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show ClipRRectLayer;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motion/fixtures/resolve_rounds.dart';
import 'support/page_zoom.dart';

const _card = Key('card');
const _page = Key('page');

// Each case runs on flat glass and on the liquid renderer.
GlassRenderer _renderer = const FlatGlassRenderer();

Widget _app(GlobalKey<NavigatorState> navigator, MotionSource link) =>
    WidgetsApp(
      navigatorKey: navigator,
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, child) =>
          GlassScope(renderer: _renderer, child: child!),
      home: ColoredBox(
        color: const Color(0xFFF2F2F7),
        child: Align(
          alignment: const Alignment(0, -0.3),
          child: GlassZoomSource(
            source: link,
            borderRadius: BorderRadius.circular(16),
            child: const SizedBox(
              key: _card,
              width: 160,
              height: 100,
              child: ColoredBox(color: Color(0xFF3478F6)),
            ),
          ),
        ),
      ),
    );

Route<void> _route(MotionSource link) => GlassPageRoute<void>(
  source: link,
  builder: (context) => const ColoredBox(
    key: _page,
    color: Color(0xFFFFFFFF),
    child: Center(child: Text('Detail')),
  ),
);

void main() {
  for (final renderer in const [FlatGlassRenderer(), LiquidGlassRenderer()]) {
    group('${renderer.runtimeType}', () {
      setUp(() => _renderer = renderer);
      _cases();
    });
  }
}

void _cases() {
  testWidgets('the page grows out of the card and fills the screen; the card '
      'hides meanwhile', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    final card = tester.getRect(find.byKey(_card));
    navigator.currentState!.push(_route(link));
    await tester.pump();
    await tester.pump(glassPumpStep);
    final early = tester.getRect(find.byKey(_page));
    expect(early.width, lessThan(402));
    expect(early.width, greaterThan(card.width - 1));
    expect(
      await tester.settleMotion(),
      lessThan(90),
      reason: 'it rests within 90 frames',
    );
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    expect(link.isHidden, isTrue);
  });

  testWidgets('a shown page at rest runs no resolve round for its source in '
      'frames drawn for something else', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();
    expect(
      await viewFlushesPerFrame(
        tester,
        frames: 4,
        frame: () => frameDrivenElsewhere(tester),
      ),
      [1, 1, 1, 1],
    );
  });

  testWidgets('a pop zooms back into the card, which shows again', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    final card = tester.getRect(find.byKey(_card));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.pumpMotionFrames(10);
    final shrinking = tester.getRect(find.byKey(_page));
    expect(shrinking.width, lessThan(402));
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
    expect(tester.getRect(find.byKey(_card)), card);
  });

  testWidgets('a pop in the same frame as the push waits for it: the page '
      'fills the screen, then zooms back into the card, which shows again', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    final card = tester.getRect(find.byKey(_card));
    var popped = false;
    unawaited(
      navigator.currentState!.push(_route(link)).then((_) => popped = true),
    );
    navigator.currentState!.pop();
    await tester.pump();
    var widest = 0.0;
    var frames = 0;
    for (; frames < 200 && find.byKey(_page).evaluate().isNotEmpty; frames++) {
      await tester.pump(glassPumpStep);
      if (find.byKey(_page).evaluate().isEmpty) break;
      final page = tester.getRect(find.byKey(_page));
      if (page.width > widest) widest = page.width;
      if (page.width > 401.5) expect(link.isHidden, isTrue);
    }
    expect(widest, moreOrLessEquals(402, epsilon: 0.5));
    expect(frames, greaterThan(40), reason: 'the pop ran after the push');
    await tester.pumpMotionFrames(30);
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
    expect(tester.getRect(find.byKey(_card)), card);
    expect(popped, isTrue);
  });

  testWidgets('a drag down past the threshold dismisses, a short one '
      'returns', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 8));
      await tester.pump(glassPumpStep);
    }
    expect(tester.getRect(find.byKey(_page)).width, lessThan(402));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.settleMotion();
    expect(find.byKey(_page), findsOneWidget, reason: 'a short drag returns');
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('a drag from the leading edge takes the page with no cones '
      'and pops it only past 200 points from where it began, where a drag '
      'elsewhere pops past 150 (measured)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();

    Future<void> edgeDrag(int moves) async {
      final gesture = await tester.startGesture(const Offset(5, 400));
      for (var i = 0; i < moves; i++) {
        await gesture.moveBy(const Offset(4, 0));
        await tester.pump(glassPumpStep);
      }
      expect(tester.getRect(find.byKey(_page)).width, lessThan(402));
      await gesture.up();
      await tester.settleMotion();
    }

    await edgeDrag(40);
    expect(find.byKey(_page), findsOneWidget, reason: '148 + 25 < 200');
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    await edgeDrag(60);
    expect(find.byKey(_page), findsNothing, reason: '228 + 25 > 200');

    navigator.currentState!.push(_route(link));
    await tester.settleMotion();
    await tester.flingFrom(const Offset(5, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(
      find.byKey(_page),
      findsNothing,
      reason: 'a swipe down from the edge strip is the swipe down',
    );
  });

  testWidgets('two fingers pinching in shrink the page about the point '
      'between them, held over a quarter of its size by a rubber band, and '
      'pop it when released under half its size or 200 points lower; '
      'otherwise it returns (measured)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();

    Future<List<TestGesture>> pinch(double span, {double drop = 0}) async {
      final fingers = [
        await tester.startGesture(const Offset(150, 400), pointer: 1),
        await tester.startGesture(const Offset(250, 400), pointer: 2),
      ];
      const steps = 10;
      final inward = (100 - span) / 2 / steps;
      for (var i = 0; i < steps; i++) {
        await fingers[0].moveBy(Offset(inward, drop / steps));
        await fingers[1].moveBy(Offset(-inward, drop / steps));
        await tester.pump(glassPumpStep);
      }
      // The page follows the fingers on the drag's tracking spring, so it
      // comes to the frame they hold a few frames after they stop.
      await tester.pumpMotionFrames(10);
      return fingers;
    }

    Future<void> release(List<TestGesture> fingers) async {
      for (final finger in fingers) {
        await finger.up();
      }
      await tester.settleMotion();
    }

    var fingers = await pinch(70);
    final held = tester.getRect(find.byKey(_page));
    expect(held.width, moreOrLessEquals(402 * 0.7, epsilon: 0.5));
    expect(
      held.center,
      offsetMoreOrLessEquals(
        const Offset(200 + 1 * 0.7, 400 + 37 * 0.7),
        epsilon: 0.5,
      ),
    );
    await release(fingers);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );

    await release(await pinch(70, drop: 250));
    expect(find.byKey(_page), findsNothing);

    navigator.currentState!.push(_route(link));
    await tester.settleMotion();
    fingers = await pinch(10);
    expect(
      tester.getRect(find.byKey(_page)).width,
      moreOrLessEquals(402 * 0.2048, epsilon: 0.5),
      reason: '0.1 shows 0.25 less a resisted 0.15 over 0.1',
    );
    await release(fingers);
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('a pinch whose one move closes the fingers to 0.4 of their '
      'span and lifts at once pops the page', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();

    final fingers = [
      await tester.startGesture(const Offset(150, 400), pointer: 1),
      await tester.startGesture(const Offset(250, 400), pointer: 2),
    ];
    await fingers[0].moveBy(const Offset(60, 0));
    await tester.pump(glassPumpStep);
    for (final finger in fingers) {
      await finger.up();
    }
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
  });

  Future<void> pushRefused(
    WidgetTester tester, {
    Color? dim,
  }) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(
      GlassPageRoute<void>(
        source: link,
        zoomDismissShouldBegin: () => false,
        zoomDimmingColor: dim,
        builder: (context) => const ColoredBox(
          key: _page,
          color: Color(0xFFFFFFFF),
          child: Center(child: Text('Detail')),
        ),
      ),
    );
  }

  testWidgets('a gate that refuses keeps the page under a drag', (
    tester,
  ) async {
    await pushRefused(tester);
    await tester.settleMotion();
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
  });

  testWidgets("a route's own dimming color dims the page below", (
    tester,
  ) async {
    const dim = Color(0x40FF0000);
    await pushRefused(tester, dim: dim);
    await tester.pumpMotionFrames(20);
    expect(
      find.byType(Navigator),
      dimsThePageBelow(dim, strength: 0.9),
      reason: 'the dimming color of its own, near full strength',
    );
  });

  testWidgets('the page underneath recedes about its center while the page '
      'zooms over it, and comes back as it zooms out', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    final card = tester.getRect(find.byKey(_card));
    navigator.currentState!.push(_route(link));
    await tester.settleMotion();
    // At rest the page underneath stops painting; a finger that takes the
    // page shows it again, receded in full.
    final gesture = await tester.startGesture(const Offset(200, 400));
    await gesture.moveBy(const Offset(0, 12));
    await tester.pump(glassPumpStep);
    const scale = (402 - 104 / 3) / 402;
    const center = Offset(201, 437);
    // The zoom draws a copy of the card in the page; the source comes first.
    final receded = tester.getRect(find.byKey(_card).first);
    expect(receded.width, moreOrLessEquals(160 * scale, epsilon: 0.01));
    expect(
      receded.center,
      offsetMoreOrLessEquals(center + (card.center - center) * scale),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(tester.getRect(find.byKey(_card).first), card);
  });

  testWidgets('under Reduce Motion the page fades in and out in place, the '
      'source left showing and the page underneath where it is', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(disableAnimations: true),
        child: _app(navigator, link),
      ),
    );
    final card = tester.getRect(find.byKey(_card));
    navigator.currentState!.push(_route(link));
    await tester.pump();
    await tester.pumpMotionFrames(3);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    expect(link.isHidden, isFalse);
    expect(tester.getRect(find.byKey(_card).first), card);
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.pumpMotionFrames(3);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    expect(tester.getRect(find.byKey(_card).first), card);
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('a bar button zooms the page out of its place in the bar', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(
      WidgetsApp(
        navigatorKey: navigator,
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) =>
            GlassScope(renderer: _renderer, child: child!),
        home: GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Notes'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(key: Key('new'), dimension: 22),
                semanticLabel: 'New',
                zoomSource: link,
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpMotionFrames(2);
    final button = tester.getRect(find.byKey(const Key('new')));
    navigator.currentState!.push(_route(link));
    await tester.pump();
    await tester.pump(glassPumpStep);
    final early = tester.getRect(find.byKey(_page));
    expect(early.width, lessThan(200));
    expect((early.center - button.center).distance, lessThan(60));
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    navigator.currentState!.pop();
    await tester.pumpMotionFrames(12);
    final late = tester.getRect(find.byKey(_page));
    expect(late.width, lessThan(260));
    expect((late.center - button.center).distance, lessThan(120));
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
    expect(find.byKey(const Key('new')), findsOneWidget);
  });

  testWidgets('a page out of a glass button starts as its capsule and lands '
      'in it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    late BuildContext home;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) =>
            GlassScope(renderer: _renderer, child: child!),
        home: Builder(
          builder: (context) {
            home = context;
            return Center(
              child: GlassZoomSource(
                source: link,
                child: GlassButton(
                  onPressed: () {},
                  child: const SizedBox(width: 120, height: 20),
                ),
              ),
            );
          },
        ),
      ),
    );
    final button = link.geometry!.rect;
    final half = button.height / 2;
    expect(link.geometry!.borderRadius, BorderRadius.circular(half));

    // The container the zoom clips the page to, where it is no larger than
    // the button.
    Iterable<RRect> landed() => tester.layers
        .whereType<ClipRRectLayer>()
        .map((layer) => layer.clipRRect!)
        .where((clip) => clip.width < button.width + 1);
    final navigator = Navigator.of(home);
    unawaited(navigator.push(_route(link)));
    await tester.pump();
    expect(landed().single.tlRadiusX, moreOrLessEquals(half, epsilon: 0.5));
    await tester.settleMotion();
    expect(landed(), isEmpty);

    navigator.pop();
    var frames = 0;
    while (link.isHidden) {
      await tester.pump(glassPumpStep);
      for (final clip in landed()) {
        frames++;
        expect(clip.tlRadiusX, moreOrLessEquals(half, epsilon: 1));
        expect(clip.brRadiusX, moreOrLessEquals(half, epsilon: 1));
      }
    }
    expect(frames, greaterThan(3));
  });

  testWidgets("a bar button zooms the page out of its capsule and back into "
      "it: the bar hides the capsule's glass while the page holds it", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(
      WidgetsApp(
        navigatorKey: navigator,
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) =>
            GlassScope(renderer: _renderer, child: child!),
        home: GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Notes'),
            trailing: [
              GlassBarItem(
                icon: const SizedBox.square(key: Key('new'), dimension: 22),
                semanticLabel: 'New',
                zoomSource: link,
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.settleMotion();
    final glyph = tester.getRect(find.byKey(const Key('new')));
    Iterable<Rect> capsules() => [
      for (final probe in tester.probeGlassContainers(
        find.byType(GlassContainer),
      ))
        for (final body in probe.unions)
          if (body.frame.rect != null && body.isShown) body.scaledRect,
    ].where((rect) => rect.contains(glyph.center));
    final capsule = capsules().single;
    expect(capsule.width, greaterThan(glyph.width + 8));
    expect(link.geometry?.rect, rectMoreOrLessEquals(capsule, epsilon: 0.01));
    navigator.currentState!.push(_route(link));
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(link.isHidden, isTrue);
    expect(capsules(), isEmpty);
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.pumpMotionFrames(6);
    expect(link.isHidden, isTrue);
    expect(capsules(), isEmpty);
    await tester.settleMotion();
    expect(link.isHidden, isFalse);
    expect(capsules().single, rectMoreOrLessEquals(capsule, epsilon: 0.01));
  });

  Route<void> listRoute(
    MotionSource link, {
    int rows = 40,
    bool? primary,
  }) => GlassPageRoute<void>(
    source: link,
    builder: (context) => ColoredBox(
      key: _page,
      color: const Color(0xFFFFFFFF),
      child: ListView(
        primary: primary,
        children: [
          for (var i = 0; i < rows; i++)
            SizedBox(height: 44, child: Text('Row $i')),
        ],
      ),
    ),
  );

  ScrollPosition listOf(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(_page),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  Future<TestGesture> dragDown(
    WidgetTester tester,
    double travel,
    double step,
  ) async {
    final gesture = await tester.startGesture(const Offset(200, 400));
    for (var moved = 0.0; moved < travel; moved += step) {
      await gesture.moveBy(Offset(0, step));
      await tester.pump(glassPumpStep);
    }
    return gesture;
  }

  // A frame apart, 3 points a move project short of 150 points, 10 and 24
  // past them.
  for (final (step, closes) in [(3.0, false), (10.0, true), (24.0, true)]) {
    testWidgets('over a list at its top a swipe down in $step point steps '
        'shrinks the page, the list kept still, and lets it go where its '
        'travel and speed project past 150 points', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      final link = MotionSource();
      await tester.pumpWidget(_app(navigator, link));
      navigator.currentState!.push(listRoute(link));
      await tester.settleMotion();
      final gesture = await dragDown(tester, 120, step);
      expect(tester.getRect(find.byKey(_page)).width, lessThan(395));
      expect(listOf(tester).pixels, 0);
      await gesture.up();
      await tester.settleMotion();
      if (closes) {
        expect(find.byKey(_page), findsNothing);
        expect(link.isHidden, isFalse);
      } else {
        expect(
          tester.getRect(find.byKey(_page)),
          const Rect.fromLTWH(0, 0, 402, 874),
        );
      }
    });
  }

  testWidgets('on a desktop a list keeps a swipe down from its top unless it '
      'is primary, as Flutter hands the primary controller on there', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(listRoute(link));
    await tester.settleMotion();
    var gesture = await dragDown(tester, 120, 10);
    expect(tester.getRect(find.byKey(_page)).width, 402);
    await gesture.up();
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.settleMotion();

    navigator.currentState!.push(listRoute(link, primary: true));
    await tester.settleMotion();
    gesture = await dragDown(tester, 120, 10);
    expect(tester.getRect(find.byKey(_page)).width, lessThan(395));
    expect(listOf(tester).pixels, 0);
    await gesture.up();
    await tester.settleMotion();
    expect(find.byKey(_page), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('over a list scrolled down the list scrolls and the page '
      'stays, also when the same drag carries the list past its top', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(listRoute(link));
    await tester.settleMotion();
    for (final step in [3.0, 24.0]) {
      listOf(tester).jumpTo(300);
      await tester.pump();
      var gesture = await dragDown(tester, 120, step);
      expect(
        tester.getRect(find.byKey(_page)),
        const Rect.fromLTWH(0, 0, 402, 874),
      );
      expect(listOf(tester).pixels, lessThan(300));
      await gesture.up();
      await tester.settleMotion();
      listOf(tester).jumpTo(100);
      await tester.pump();
      gesture = await dragDown(tester, 300, step);
      expect(listOf(tester).pixels, 0);
      expect(
        tester.getRect(find.byKey(_page)),
        const Rect.fromLTWH(0, 0, 402, 874),
      );
      await gesture.up();
      await tester.settleMotion();
    }
    expect(find.byKey(_page), findsOneWidget);
  });

  testWidgets('over a list a mouse, which no list drags, shrinks the page; '
      "a trackpad's pan at the list's top is the list's", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(
      GlassPageRoute<void>(
        source: link,
        builder: (context) => ListView(
          key: _page,
          physics: const BouncingScrollPhysics(),
          children: [
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('Row $i')),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    final mouse = await tester.startGesture(
      const Offset(200, 400),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 0; i < 6; i++) {
      await mouse.moveBy(const Offset(0, 10));
      await tester.pump(glassPumpStep);
    }
    expect(tester.getRect(find.byKey(_page)).width, lessThan(395));
    expect(listOf(tester).pixels, 0);
    await mouse.up();
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    final trackpad = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    await trackpad.panZoomStart(const Offset(200, 400));
    for (var i = 1; i <= 12; i++) {
      await trackpad.panZoomUpdate(
        const Offset(200, 400),
        pan: Offset(0, 10.0 * i),
      );
      await tester.pump(glassPumpStep);
    }
    expect(listOf(tester).pixels, lessThan(-5), reason: 'the list bounces');
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    await trackpad.panZoomEnd();
    await tester.settleMotion();
    expect(find.byKey(_page), findsOneWidget);
  });

  testWidgets('over a list too short to scroll a swipe down shrinks the '
      'page', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(listRoute(link, rows: 3));
    await tester.settleMotion();
    final gesture = await dragDown(tester, 120, 10);
    expect(tester.getRect(find.byKey(_page)).width, lessThan(395));
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('over a list a gate that refuses leaves the swipe to the '
      'list', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    final link = MotionSource();
    await tester.pumpWidget(_app(navigator, link));
    navigator.currentState!.push(
      GlassPageRoute<void>(
        source: link,
        zoomDismissShouldBegin: () => false,
        builder: (context) => ListView(
          key: _page,
          children: [
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('Row $i')),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    listOf(tester).jumpTo(300);
    await tester.pump();
    final gesture = await dragDown(tester, 120, 10);
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
    expect(listOf(tester).pixels, lessThan(300));
    await gesture.up();
    await tester.pumpMotionFrames(30);
    listOf(tester).jumpTo(0);
    await tester.pump();
    await tester.flingFrom(const Offset(200, 300), const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_page)),
      const Rect.fromLTWH(0, 0, 402, 874),
    );
  });

  testWidgets('without an attached source the page slides', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(navigator, MotionSource()));
    navigator.currentState!.push(_route(MotionSource()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final rect = tester.getRect(find.byKey(_page));
    expect(rect.width, closeTo(402, 1e-9), reason: 'a slide keeps the width');
    expect(rect.left, greaterThan(0));
    await tester.settleMotion();
  });
}
