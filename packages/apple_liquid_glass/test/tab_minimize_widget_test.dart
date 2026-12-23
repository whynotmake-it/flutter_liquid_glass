import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/tab_bar.dart';

class const _Placement() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text(GlassTabBar.accessoryPlacementOf(context).name);
}

Widget _scrolling({
  ScrollController? controller,
  int rows = 60,
  Listenable? rebuilds,
  bool largeTitle = false,
}) {
  Widget content() => GlassContentScroll(
    notificationPredicate: (notification) => notification.depth == 0,
    child: ListView(
      controller: controller,
      children: [
        for (var r = 0; r < rows; r++) SizedBox(key: ValueKey(r), height: 50),
      ],
    ),
  );
  return GlassPageScaffold(
    navigationBar: largeTitle
        ? const GlassNavigationBar(largeTitle: Text('Notes'))
        : null,
    child: rebuilds == null
        ? content()
        : ListenableBuilder(
            listenable: rebuilds,
            builder: (context, _) => content(),
          ),
  );
}

Widget _app({
  required GlassTabBarMinimizeBehavior behavior,
  ScrollController? controller,
  int rows = 60,
  Widget? accessory,
  GlassTabController? tabs,
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  bool landscape = false,
  bool composited = false,
  Widget? badge,
  Listenable? rebuilds,
  bool largeTitle = false,
}) => MediaQuery(
  data: landscape
      ? const MediaQueryData(
          size: Size(874, 402),
          devicePixelRatio: 3,
          padding: EdgeInsets.only(left: 62, right: 62, bottom: 20),
        )
      : MediaQueryData(
          size: GlassTestWindows.iPhone.size,
          devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
          padding: GlassTestWindows.iPhone.padding,
        ),
  child: Directionality(
    textDirection: direction,
    child: GlassTestScope(
      child: MotionTraitsOverride(
        reduceMotion: reduceMotion,
        child: GlassTabScaffold(
          controller: tabs,
          minimizeBehavior: behavior,
          bottomAccessory: accessory,
          tabs: [
            for (final (i, name) in ['One', 'Two', 'Three'].indexed)
              GlassTab(
                id: name,
                icon: composited
                    ? RepaintBoundary(
                        key: Key('boundary $i'),
                        child: SizedBox.square(
                          key: Key('glyph $i'),
                          dimension: 24,
                        ),
                      )
                    : SizedBox.square(key: Key('glyph $i'), dimension: 24),
                label: Text(name),
                badge: i == 0 ? badge : null,
                builder: (context) => _scrolling(
                  controller: controller,
                  rows: rows,
                  rebuilds: rebuilds,
                  largeTitle: largeTitle,
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);

bool _expanded(WidgetTester tester) => tabBarBody(tester).width > 100;

// Whether the bar's motion holds it minimized, set in the frame a scroll
// decides it, before the morph moves anything.
bool _minimized(WidgetTester tester) => tester
    .widgetList<MotionScope>(find.byType(MotionScope))
    .map((scope) => scope.motion)
    .whereType<TabBarMinimizeMotion>()
    .single
    .minimized;

// The bar's own glass in the selector's box.
Rect _localBody(WidgetTester tester) {
  final body = find
      .descendant(
        of: find.byType(RawGlassSelector),
        matching: find.byType(GlassSurface),
      )
      .first;
  return tester.widget<GlassSurface>(body).frame!.value.rect ??
      Offset.zero & tester.getSize(body);
}

// The fade, blur and transform of the bar's content mid-morph: an opacity
// layer over a blur over a transform, or null before the morph.
(int, double, Matrix4)? _snapshot(WidgetTester tester) {
  (int, double, Matrix4)? found;
  void walk(Layer layer) {
    if (found != null) return;
    if (layer case OpacityLayer(
      firstChild: ImageFilterLayer(
        :final imageFilter?,
        firstChild: TransformLayer(:final transform?),
      ),
      :final alpha?,
    )) {
      final sigma = RegExp(r'blur\(([\d.]+)').firstMatch('$imageFilter');
      if (sigma != null) {
        found = (alpha, double.parse(sigma.group(1)!), transform);
        return;
      }
    }
    if (layer is ContainerLayer) {
      for (var c = layer.firstChild; c != null; c = c.nextSibling) {
        walk(c);
      }
    }
  }

  walk(tester.binding.renderViews.first.debugLayer!);
  return found;
}

void main() {
  testWidgets('a bar that does not opt in never minimizes', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(behavior: GlassTabBarMinimizeBehavior.automatic),
    );
    await tester.pump();
    await dragContentUp(tester, 300);
    expect(_expanded(tester), isTrue);
  });

  for (final direction in TextDirection.values) {
    testWidgets("mid-morph the bar's content fades as 1 - p, blurs to 4p and "
        'scales toward 48 / 62 with its top left on the glass, '
        '${direction.name}', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          direction: direction,
          composited: true,
        ),
      );
      await tester.pump();
      final bar = _localBody(tester);
      final gesture = await tester.startGesture(const Offset(201, 400));
      for (var i = 0; i < 30 && _snapshot(tester) == null; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(glassPumpStep);
      }
      await tester.pump(glassPumpStep);
      final (alpha, sigma, transform) = _snapshot(tester)!;
      final p = 1 - alpha / 255;
      expect(p, inExclusiveRange(0.05, 0.95));
      expect(sigma, closeTo(4 * p, 0.05));
      expect(transform.entry(0, 0), closeTo(1 + (48 / 62 - 1) * p, 0.01));
      expect(transform.entry(1, 1), transform.entry(0, 0));
      final body = _localBody(tester);
      final corner = MatrixUtils.transformPoint(transform, bar.topLeft);
      expect(corner.dx, closeTo(body.left, 0.5));
      expect(corner.dy, closeTo(body.top, 0.5));
      await gesture.up();
      await tester.settleMotion();
    });
  }

  testWidgets("the selected tab's badge travels to the minimized circle, "
      "from 5 to 7 inside the glyph's trailing edge and from 2 below the "
      "button's top to 2 below the circle's (iOS 27.2 simulator)", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        composited: true,
        badge: const RepaintBoundary(
          key: Key('badge'),
          child: SizedBox.square(dimension: 18),
        ),
      ),
    );
    await tester.pump();
    // The badge from the glyph, in the selected copy's own space.
    Offset badgeFromGlyph() {
      final selected = find.byWidgetPredicate(
        (widget) => switch (widget.key) {
          ValueKey(value: (1, _)) => true,
          _ => false,
        },
        skipOffstage: false,
      );
      Offset at(Key key) {
        final box = tester.renderObject<RenderBox>(
          find.descendant(
            of: selected,
            matching: find.byKey(key, skipOffstage: false),
            skipOffstage: false,
          ),
        );
        return (box.debugLayer! as OffsetLayer).offset;
      }

      return at(const Key('badge')) - at(const Key('boundary 0'));
    }

    expect(badgeFromGlyph().dx, closeTo(24 - 5, 0.01));
    expect(badgeFromGlyph().dy, closeTo((4 + 2) - (24 - 12), 0.01));
    await dragContentUp(tester, 200);
    expect(_expanded(tester), isFalse);
    expect(badgeFromGlyph().dx, closeTo(24 - 7, 0.01));
    expect(badgeFromGlyph().dy, closeTo(2 - (24 - 12), 0.01));
  });

  testWidgets('an accessory set or taken away materializes over 0.3 s, '
      "easing in and out, as UIKit's setBottomAccessory(animated:) does", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    const behavior = GlassTabBarMinimizeBehavior.onScrollDown;
    await tester.pumpWidget(_app(behavior: behavior));
    await tester.pump();
    double shown() => tester
        .widgetList<GlassSurface>(find.byType(GlassSurface))
        .map((surface) => surface.frame?.value)
        .whereType<GlassFrame>()
        .where((frame) => (frame.rect?.height ?? 0) == 48)
        .single
        .opacity;
    await tester.pumpWidget(
      _app(behavior: behavior, accessory: const Text('Now playing')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(shown(), closeTo(0.5, 0.06));
    await tester.settleMotion();
    expect(shown(), 1);

    await tester.pumpWidget(_app(behavior: behavior));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Now playing'), findsOneWidget);
    expect(shown(), closeTo(0.5, 0.06));
    await tester.settleMotion();
    expect(find.text('Now playing'), findsNothing);
  });

  testWidgets('a user scroll shrinks the bar into a circle 28 points from '
      'the screen corner; a tap on it expands the bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown),
    );
    await tester.pump();
    expect(_expanded(tester), isTrue);
    await dragContentUp(tester, 200);
    expect(_expanded(tester), isFalse);
    final circle = tabBarBody(tester);
    expect(circle.left, closeTo(28, 0.5));
    expect(circle.bottom, closeTo(874 - 28, 0.5));
    expect(circle.width, closeTo(48, 0.5));
    await tester.tapAt(circle.center);
    await tester.settleMotion();
    expect(_expanded(tester), isTrue);
  });

  testWidgets('a scroll the app drives never minimizes the bar', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        controller: controller,
      ),
    );
    await tester.pump();
    controller.jumpTo(800);
    await tester.settleMotion();
    expect(_expanded(tester), isTrue);
  });

  testWidgets('content with less than 96 points to scroll never minimizes '
      'the bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown, rows: 16),
    );
    await tester.pump();
    await dragContentUp(tester, 200);
    expect(_expanded(tester), isTrue);
  });

  testWidgets('a scroll to the top the app drives leaves the bar minimized; '
      'a tap on the status bar expands it in the frame of the tap', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        controller: controller,
      ),
    );
    await tester.pump();
    await dragContentUp(tester, 200);
    expect(_expanded(tester), isFalse);
    controller.jumpTo(0);
    await tester.settleMotion();
    expect(_expanded(tester), isFalse);
    controller.jumpTo(600);
    await tester.settleMotion();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );
    await tester.pumpMotionFrames(8);
    expect(controller.offset, greaterThan(50));
    expect(tabBarBody(tester).width, greaterThan(60));
    await tester.settleMotion();
    expect(_expanded(tester), isTrue);
    expect(controller.offset, 0);
  });

  testWidgets('under onScrollUp a drag back to the start minimizes the bar, '
      'which stays minimized there', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollUp,
        controller: controller,
      ),
    );
    await tester.pump();
    controller.jumpTo(300);
    await tester.settleMotion();
    expect(_expanded(tester), isTrue);
    await dragContentUp(tester, -400);
    expect(controller.offset, 0);
    expect(_expanded(tester), isFalse);
  });

  testWidgets('an accessory stands above the bar and beside the circle '
      'once the bar has minimized', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        controller: controller,
        accessory: const SizedBox.expand(
          key: Key('accessory'),
          child: _Placement(),
        ),
      ),
    );
    await tester.pump();
    final expanded = tester.getRect(find.byKey(const Key('accessory')));
    expect(
      expanded,
      const Rect.fromLTWH(21 + 16, 874 - 21 - 62 - 8 - 48 + 8, 360 - 32, 32),
    );
    expect(find.text('expanded'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
    }
    final bottom = tester.getBottomLeft(find.byKey(const ValueKey(59))).dy;
    expect(bottom, closeTo(874 - 21 - 62 - 8 - 48, 0.5));
    controller.jumpTo(0);
    await tester.pump();
    await dragContentUp(tester, 200);
    expect(find.text('inline'), findsOneWidget);
    final inline = tester.getRect(find.byKey(const Key('accessory')));
    expect(inline.left, closeTo(21 + 7 + 48 + 14 + 16, 0.5));
    expect(inline.right, closeTo(402 - 28 - 16, 0.5));
    expect(inline.top, closeTo(874 - 21 - 62 + 7 + 8, 0.5));
  });

  testWidgets('a wide bar with an accessory stands as one group 640 wide at '
      'the middle, and minimizes into a 44 point circle at its leading end '
      'with the accessory 44 tall beside it (iOS 27.2 simulator in '
      'landscape)', (tester) async {
    GlassTestWindows.iPhoneLandscape.apply(tester);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        landscape: true,
        accessory: const SizedBox.expand(
          key: Key('accessory'),
          child: _Placement(),
        ),
      ),
    );
    await tester.pump();
    expect(tabBarBody(tester), const Rect.fromLTWH(117, 338, 640, 44));
    expect(
      tester.getRect(find.byKey(const Key('accessory'))),
      const Rect.fromLTWH(117 + 16, 282 + 8, 640 - 32, 48 - 16),
    );
    await dragContentUp(tester, 200, from: const Offset(437, 200));
    expect(find.text('inline'), findsOneWidget);
    expect(tabBarBody(tester), const Rect.fromLTWH(117, 338, 44, 44));
    final inline = tester.getRect(find.byKey(const Key('accessory')));
    expect(inline.left, closeTo(117 + 44 + 14 + 16, 0.5));
    expect(inline.right, closeTo(757 - 16, 0.5));
    expect(inline.top, closeTo(338 + 8, 0.5));
    expect(inline.bottom, closeTo(338 + 44 - 8, 0.5));
  });

  testWidgets('a wide bar that hosts nothing minimizes into a 44 point '
      "circle at its box's leading end, however wide its tabs (not "
      'measured)', (tester) async {
    GlassTestWindows.iPhoneLandscape.apply(tester);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        landscape: true,
      ),
    );
    await tester.pump();
    final expanded = tabBarBody(tester);
    expect(expanded.height, 44);
    expect(expanded.center.dx, 437);
    await dragContentUp(tester, 200, from: const Offset(437, 200));
    expect(tabBarBody(tester), const Rect.fromLTWH(38, 338, 44, 44));
  });

  testWidgets('a fling counts where the content will stop: the bar '
      'minimizes a frame into the glide, not where the content passes the '
      '64 points', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        controller: controller,
        accessory: const _Placement(),
      ),
    );
    await tester.pump();
    await tester.timedDrag(
      find.byKey(const ValueKey(3)),
      const Offset(0, -50),
      const Duration(milliseconds: 200),
    );
    int? minimizedIn;
    for (var i = 0; i < 60 && minimizedIn == null; i++) {
      await tester.pump(glassPumpStep);
      if (find.text('inline').evaluate().isNotEmpty) minimizedIn = i;
    }
    final offset = controller.offset;
    await tester.settleMotion();
    expect(controller.offset, greaterThan(64), reason: 'the glide goes on');
    expect(minimizedIn, lessThanOrEqualTo(1));
    expect(offset, lessThan(60));
  });

  testWidgets(
    'a fling into the top expands the minimized bar in the frame the content '
    'reaches the top, not at the release that aims it there',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          controller: controller,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 300);
      expect(_minimized(tester), isTrue);
      await tester.timedDragFrom(
        const Offset(201, 300),
        const Offset(0, 100),
        const Duration(milliseconds: 50),
      );
      final frames = <({double offset, bool minimized})>[];
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        frames.add((offset: controller.offset, minimized: _minimized(tester)));
      }
      final arrival = frames.indexWhere((frame) => frame.offset <= 0);
      expect(arrival, greaterThan(2), reason: 'the content glides frames');
      for (final frame in frames.take(arrival)) {
        expect(frame.minimized, isTrue, reason: 'the content at $frame');
      }
      expect(frames[arrival].minimized, isFalse);
      await tester.settleMotion();
      expect(_expanded(tester), isTrue);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a fling into the top expands the minimized bar when the page rebuilds '
    'its content scroll with a new predicate as the content glides',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final rebuilds = ValueNotifier(0);
      addTearDown(rebuilds.dispose);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          controller: controller,
          rebuilds: rebuilds,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 300);
      expect(_minimized(tester), isTrue);
      await tester.timedDragFrom(
        const Offset(201, 300),
        const Offset(0, 100),
        const Duration(milliseconds: 50),
      );
      for (var i = 0; i < 30 && controller.offset > 0; i++) {
        rebuilds.value++;
        await tester.pump(glassPumpStep);
      }
      expect(controller.offset, lessThanOrEqualTo(0));
      expect(_minimized(tester), isFalse);
      await tester.settleMotion();
      expect(_expanded(tester), isTrue);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a swipe that carries the content into the top under the finger and '
    'lets go toward it expands the minimized bar',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          controller: controller,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 200);
      expect(_minimized(tester), isTrue);
      await tester.timedDragFrom(
        const Offset(201, 300),
        const Offset(0, 300),
        const Duration(milliseconds: 60),
      );
      await tester.pumpMotionFrames(3);
      expect(_minimized(tester), isFalse);
      await tester.settleMotion();
      expect(controller.offset, 0);
      expect(_expanded(tester), isTrue);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a fling let go within a frame of the top expands the minimized bar',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          controller: controller,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 200);
      expect(_minimized(tester), isTrue);
      final start = controller.offset;
      await tester.timedDragFrom(
        const Offset(201, 300),
        Offset(0, start - 12),
        const Duration(milliseconds: 50),
      );
      expect(controller.offset, greaterThan(0));
      expect(_minimized(tester), isTrue);
      await tester.pumpMotionFrames(3);
      expect(controller.offset, lessThanOrEqualTo(0));
      expect(_minimized(tester), isFalse);
      await tester.settleMotion();
      expect(_expanded(tester), isTrue);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    "a large title's snap that sets off away from the end it settles at "
    'reads as one glide bound for that end',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          controller: controller,
          largeTitle: true,
        ),
      );
      await tester.pump();
      controller.jumpTo(70);
      await tester.settleMotion();
      final scroll = GlassChrome.maybeOf(
        tester.element(find.byType(ListView)),
      )!.active.value!;
      final heard = <(MotionScrollPhase, double?)>[];
      final phase = scroll.select((s) => (s.phase, s.glideTarget));
      void listener() {
        if (heard.isEmpty || heard.last.$1 != phase.value.$1) {
          heard.add(phase.value);
        }
      }

      phase.addRenderListener(listener);
      addTearDown(() => phase.removeRenderListener(listener));
      final gesture = await tester.createGesture();
      var time = Duration.zero;
      await gesture.down(const Offset(201, 300), timeStamp: time);
      for (var i = 0; i < 4; i++) {
        time += const Duration(milliseconds: 25);
        await gesture.moveBy(const Offset(0, 5), timeStamp: time);
        await tester.pump(const Duration(milliseconds: 25));
      }
      var lowest = controller.offset;
      controller.addListener(() {
        if (controller.offset < lowest) lowest = controller.offset;
      });
      final released = controller.offset;
      await gesture.up(timeStamp: time);
      await tester.settleMotion();
      expect(lowest, lessThan(released - 1), reason: 'it sets off up');
      expect(controller.offset, closeTo(52, 0.5));
      expect(heard.map((h) => h.$1), [
        MotionScrollPhase.dragging,
        MotionScrollPhase.decelerating,
        MotionScrollPhase.idle,
      ]);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
    }),
  );

  for (final jumps in [false, true]) {
    testWidgets(
      "an app's ${jumps ? 'jump' : 'scroll'} to the top in the middle of a "
      'glide down the list leaves the minimized bar minimized',
      (tester) async {
        GlassTestWindows.iPhone.apply(tester);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _app(
            behavior: GlassTabBarMinimizeBehavior.onScrollDown,
            controller: controller,
          ),
        );
        await tester.pump();
        await dragContentUp(tester, 200);
        expect(_minimized(tester), isTrue);
        await tester.timedDragFrom(
          const Offset(201, 600),
          const Offset(0, -300),
          const Duration(milliseconds: 100),
        );
        await tester.pumpMotionFrames(3);
        final from = controller.offset;
        if (jumps) {
          controller.jumpTo(0);
        } else {
          controller
              .animateTo(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              )
              .ignore();
        }
        for (var i = 0; i < 30; i++) {
          await tester.pump(glassPumpStep);
          expect(_minimized(tester), isTrue, reason: 'at ${controller.offset}');
        }
        await tester.settleMotion();
        expect(from, greaterThan(300), reason: 'the content glided down');
        expect(controller.offset, 0);
        expect(_expanded(tester), isFalse);
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets(
    'a drag held past the top leaves the minimized bar minimized',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          controller: controller,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 200);
      expect(_minimized(tester), isTrue);
      final gesture = await tester.startGesture(const Offset(201, 300));
      // The list's drag starts at the touch, so this frame hears a drag
      // that has not moved the content yet.
      await tester.pump(glassPumpStep);
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(glassPumpStep);
        expect(_minimized(tester), isTrue, reason: 'at ${controller.offset}');
      }
      expect(controller.offset, lessThanOrEqualTo(0));
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        expect(_minimized(tester), isTrue);
      }
      await gesture.up();
      await tester.settleMotion();
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the hint scales the accessory with the bar, as UIKit '
      'scales the whole group', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        accessory: const SizedBox.expand(key: Key('accessory')),
      ),
    );
    await tester.pump();
    final accessory = find.byKey(const Key('accessory'));
    final bar = find.byType(RawGlassSelector);
    final restAccessory = tester.getRect(accessory).width;
    final restBar = tester.getRect(bar).width;
    final gesture = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -4));
      await tester.pump(glassPumpStep);
    }
    await tester.pumpMotionFrames(10);
    final accessoryScale = tester.getRect(accessory).width / restAccessory;
    final barScale = tester.getRect(bar).width / restBar;
    expect(barScale, lessThan(0.999));
    expect(accessoryScale, closeTo(barScale, 1e-6));
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a tab switched to in the middle of a scroll leaves the bar '
      'with no hint, and the next scroll minimizes it and a tap expands it', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final tabs = GlassTabController();
    addTearDown(tabs.dispose);
    await tester.pumpWidget(
      _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown, tabs: tabs),
    );
    await tester.pump();
    final bar = find.byType(RawGlassSelector);
    final rest = tester.getRect(bar).width;
    final gesture = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -4));
      await tester.pump(glassPumpStep);
    }
    await tester.pumpMotionFrames(120);
    expect(tester.getRect(bar).width, lessThan(rest - 0.1));
    tabs.selectedTab = 'Two';
    await tester.pumpMotionFrames(120);
    expect(tester.getRect(bar).width, closeTo(rest, 1e-6));
    await gesture.up();
    await tester.settleMotion();
    expect(tester.getRect(bar).width, closeTo(rest, 1e-6));

    await dragContentUp(tester, 200);
    expect(_expanded(tester), isFalse);
    await tester.tapAt(tabBarBody(tester).center);
    await tester.settleMotion();
    expect(_expanded(tester), isTrue);
  });

  testWidgets('a tab switched to starts its first scroll from its own '
      'offset, not the one the tab left was at', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final tabs = GlassTabController();
    addTearDown(tabs.dispose);
    await tester.pumpWidget(
      _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown, tabs: tabs),
    );
    await tester.pump();
    tabs.selectedTab = 'Two';
    await tester.settleMotion();
    await dragContentUp(tester, 600);
    expect(_expanded(tester), isFalse);
    await tester.tapAt(tabBarBody(tester).center);
    await tester.settleMotion();
    expect(_expanded(tester), isTrue);

    tabs.selectedTab = 'One';
    await tester.settleMotion();
    final gesture = await tester.startGesture(const Offset(201, 400));
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(0, -2));
      await tester.pump(glassPumpStep);
    }
    tabs.selectedTab = 'Two';
    await tester.pumpMotionFrames(120);
    await gesture.up();
    await tester.settleMotion();

    await dragContentUp(tester, -30);
    expect(_expanded(tester), isTrue, reason: 'a scroll toward the start');
  });

  group('a finger on the circle', () {
    // The bar minimized over a page pushed on the first tab, so that a
    // selection of the selected tab, which pops it, shows.
    Future<(Rect, GlassTabController)> minimized(
      WidgetTester tester, {
      List<String?>? selected,
      bool reduceMotion = false,
    }) async {
      GlassTestWindows.iPhone.apply(tester);
      final tabs = GlassTabController(initialTab: 'One')
        ..setPages('One', [GlassPage(child: _scrolling())]);
      addTearDown(tabs.dispose);
      var last = tabs.selectedTab;
      tabs.addListener(() {
        if (tabs.selectedTab == last) return;
        last = tabs.selectedTab;
        selected?.add(last);
      });
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          tabs: tabs,
          reduceMotion: reduceMotion,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 200);
      return (tabBarBody(tester), tabs);
    }

    testWidgets('lifts it to 64 points, and however long it stays, the lift '
        'expands the bar and selects nothing', (tester) async {
      final selected = <String?>[];
      final (circle, tabs) = await minimized(tester, selected: selected);
      final gesture = await tester.startGesture(circle.center);
      await tester.pumpMotionFrames(120);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpMotionFrames(120);
      expect(tabBarBody(tester).width, closeTo(64, 0.5));
      await gesture.up();
      await tester.settleMotion();
      expect(_expanded(tester), isTrue);
      expect(selected, isEmpty);
      expect(tabs.pagesOf('One'), hasLength(1), reason: 'nothing popped');
    });

    testWidgets('under Reduce Motion lifts nothing and still expands the '
        'bar', (tester) async {
      final (circle, _) = await minimized(tester, reduceMotion: true);
      final gesture = await tester.startGesture(circle.center);
      await tester.pumpMotionFrames(120);
      expect(tabBarBody(tester).width, closeTo(circle.width, 0.5));
      await gesture.up();
      await tester.settleMotion();
      expect(_expanded(tester), isTrue);
    });

    testWidgets('a quick tap expands the bar and selects nothing', (
      tester,
    ) async {
      final selected = <String?>[];
      final (circle, tabs) = await minimized(tester, selected: selected);
      await tester.tapAt(circle.center);
      await tester.settleMotion();
      expect(_expanded(tester), isTrue);
      expect(selected, isEmpty);
      expect(tabs.pagesOf('One'), hasLength(1), reason: 'nothing popped');
    });

    testWidgets('moved along the bar, expands it under the finger and selects '
        'the tab it lifts over', (tester) async {
      final selected = <String?>[];
      final (circle, _) = await minimized(tester, selected: selected);
      final gesture = await tester.startGesture(circle.center);
      await tester.pump(glassPumpStep);
      await gesture.moveBy(const Offset(4, 0));
      await tester.pump(glassPumpStep);
      await tester.pump(glassPumpStep);
      final early = tabBarBody(tester).width;
      expect(early, lessThan(200));
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(7, 0));
        await tester.pump(glassPumpStep);
      }
      await tester.pumpMotionFrames(120);
      expect(tabBarBody(tester).width, closeTo(274, 8));
      expect(selected, isEmpty);
      await gesture.up();
      await tester.settleMotion();
      expect(selected, ['Two']);
      expect(_expanded(tester), isTrue);
    });

    testWidgets('in a right-to-left bar stands at the right', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          direction: TextDirection.rtl,
        ),
      );
      await tester.pump();
      await dragContentUp(tester, 200);
      final circle = tabBarBody(tester);
      expect(circle.right, closeTo(402 - 28, 0.5));
      expect(circle.width, closeTo(48, 0.5));
    });

    testWidgets('leaves what is beside the circle to its owner', (
      tester,
    ) async {
      final (circle, _) = await minimized(tester);
      final beside = circle.center + const Offset(120, 0);
      final at = tester.hitTestOnBinding(beside);
      expect(
        at.path.any(
          (entry) => entry.target.runtimeType.toString().contains('Selector'),
        ),
        isFalse,
      );
    });
  });

  group('the morph', () {
    Future<void> scrolled(WidgetTester tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown),
      );
      await tester.pump();
      final gesture = await tester.startGesture(const Offset(201, 400));
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(glassPumpStep);
      }
      await gesture.up();
    }

    testWidgets('keeps the selector and its state from start to end', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown),
      );
      await tester.pump();
      final before = tester.state(find.byType(RawGlassSelector));
      await dragContentUp(tester, 200);
      expect(tester.state(find.byType(RawGlassSelector)), same(before));
      await tester.tapAt(tabBarBody(tester).center);
      await tester.settleMotion();
      expect(tester.state(find.byType(RawGlassSelector)), same(before));
    });

    testWidgets('moves the bar without a jump and centers the glyph in the '
        'circle', (tester) async {
      await scrolled(tester);
      final glyph = find.byKey(const Key('glyph 0'), skipOffstage: false).last;
      var last = tester.getCenter(glyph);
      for (var i = 0; i < 120; i++) {
        await tester.pump(glassPumpStep);
        final now = tester.getCenter(glyph);
        expect((now - last).distance, lessThan(30));
        last = now;
      }
      final circle = tabBarBody(tester);
      expect((last - circle.center).distance, lessThan(0.5));
    });

    testWidgets('carries the accessory content with its glass, and a touch '
        'beside the circle reaches the accessory', (tester) async {
      var taps = 0;
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          behavior: GlassTabBarMinimizeBehavior.onScrollDown,
          accessory: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.expand(key: Key('accessory')),
          ),
        ),
      );
      await tester.pump();
      final accessory = find.byKey(const Key('accessory'));
      final top = tester.getRect(accessory);
      final gesture = await tester.startGesture(const Offset(201, 400));
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump(glassPumpStep);
      }
      await gesture.up();
      var last = tester.getCenter(accessory);
      for (var i = 0; i < 120; i++) {
        await tester.pump(glassPumpStep);
        final now = tester.getCenter(accessory);
        expect((now - last).distance, lessThan(30));
        last = now;
      }
      expect(last.dy, greaterThan(top.center.dy + 40));
      await tester.tapAt(last);
      await tester.settleMotion();
      expect(taps, 1);
    });

    testWidgets('brings the lens back as the bar rests', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(behavior: GlassTabBarMinimizeBehavior.onScrollDown),
      );
      await tester.pump();
      GlassFrame lens() => tester
          .widget<GlassSurface>(
            find
                .descendant(
                  of: find.byType(RawGlassSelector),
                  matching: find.byType(GlassSurface),
                )
                .last,
          )
          .frame!
          .value;
      expect(lens().opacity, 1);
      await dragContentUp(tester, 200);
      expect(lens().opacity, 0);
      await tester.tapAt(tabBarBody(tester).center);
      await tester.settleMotion();
      expect(lens().opacity, 1);
    });
  });
}
