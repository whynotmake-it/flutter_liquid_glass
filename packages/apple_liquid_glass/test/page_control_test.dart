import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/page_control_motion.dart'
    show PageControlTuning;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/device_time.dart';

Widget _app(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MediaQuery(
      data: const MediaQueryData(),
      child: Directionality(
        textDirection: direction,
        child: Center(child: child),
      ),
    );

class const _Pages({
  final List<int>? picks,
  final bool accept = true,
  final int start = 2,
}) extends StatefulWidget {
  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState() extends State<_Pages> {
  late int page = widget.start;

  @override
  Widget build(BuildContext context) => GlassPageControl(
    count: 5,
    page: page,
    semanticLabel: 'Pages',
    onChanged: (next) {
      widget.picks?.add(next);
      if (widget.accept) setState(() => page = next);
    },
  );
}

const _pitch = Offset(
  PageControlTuning.indicatorSize + PageControlTuning.spacing,
  0,
);

Offset _dot(Rect box, int index) =>
    box.centerLeft +
    const Offset(
      PageControlTuning.padding + PageControlTuning.indicatorSize / 2,
      0,
    ) +
    _pitch * index.toDouble();

Widget _keyApp(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => Directionality(
        textDirection: direction,
        child: Center(child: child),
      ),
    );

void main() {
  test('the pages run its direction, or else the reading direction', () {
    RawGlassPageControl control([AxisDirection? direction]) =>
        RawGlassPageControl(
          count: 3,
          page: 0,
          onChanged: null,
          direction: direction,
          builder: (context, details) => const SizedBox(),
        );
    expect(control().directionIn(TextDirection.ltr), AxisDirection.right);
    expect(control().directionIn(TextDirection.rtl), AxisDirection.left);
    expect(control().directionIn(null), AxisDirection.right);
    expect(
      control(AxisDirection.down).directionIn(TextDirection.rtl),
      AxisDirection.down,
    );
  });

  testWidgets("the dots' box follows the text size: 8.67 up to Medium, 9.67 "
      'at Large, 11 at Extra Large, 12 from Extra Extra Large', (tester) async {
    for (final (body, box) in [
      (14.0, 8.67),
      (17.0, 9.67),
      (19.0, 11.0),
      (21.0, 12.0),
      (23.0, 12.0),
    ]) {
      final scaler = TextScaler.linear(body / 17);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: scaler),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: GlassPageControl(count: 5, page: 0, onChanged: (_) {}),
            ),
          ),
        ),
      );
      final size = Size(5 * box + 4 * 8 + 28, box + 16);
      final scale = GlassTextScale.of(
        tester.element(find.byType(GlassPageControl)),
      );
      expect(GlassPageControl.sizeFor(5, scale), size);
      final drawn = tester.getSize(find.byType(GlassPageControl));
      expect(drawn.width, moreOrLessEquals(size.width, epsilon: 0.01));
      expect(drawn.height, moreOrLessEquals(size.height, epsilon: 0.01));
    }
  });

  testWidgets('a count that changes at a large text size keeps the '
      "dots' accessibility box", (tester) async {
    Widget control(int count) => MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(23 / 17)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: GlassPageControl(count: count, page: 0, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pumpWidget(control(5));
    await tester.pumpWidget(control(6));
    final drawn = tester.getSize(find.byType(GlassPageControl));
    expect(drawn.width, moreOrLessEquals(6 * 12 + 5 * 8 + 28, epsilon: 0.01));
    expect(drawn.height, moreOrLessEquals(12 + 16, epsilon: 0.01));
  });

  testWidgets('a tap on either half steps toward it on the lift', (
    tester,
  ) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Pages(picks: picks)));
    final box = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(box.centerRight - const Offset(6, 0));
    await tester.pump();
    await tester.tapAt(box.centerLeft + const Offset(6, 0));
    await tester.pump();
    await tester.tapAt(box.centerLeft + const Offset(6, 0));
    await tester.pump();
    expect(picks, [3, 2, 1]);
  });

  testWidgets('a finger that rests 0.15 s scrubs: it follows the nearest dot '
      'and plays a selection haptic per page', (tester) async {
    final haptics = MotionHapticRecorder();
    final picks = <int>[];
    await tester.pumpWidget(
      MotionHapticScope(
        player: haptics,
        child: _app(_Pages(picks: picks)),
      ),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    final gesture = await tester.startGesture(box.center);
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(5, 0));
      await tester.pump(const Duration(milliseconds: 25));
    }
    await gesture.up();
    await tester.pump();
    expect(picks, [3, 4]);
    expect(haptics.played, hasLength(2));
  });

  testWidgets("a finger resting on another page's dot keeps the page, and a "
      'slide lifted within 0.15 s taps', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Pages(picks: picks)));
    final box = tester.getRect(find.byType(GlassPageControl));
    final resting = await tester.startGesture(box.center + _pitch * 2);
    await tester.pump(const Duration(milliseconds: 300));
    await resting.up();
    await tester.pump();
    expect(picks, isEmpty);

    final sliding = await tester.startGesture(box.center);
    await sliding.moveBy(_pitch * 2);
    await tester.pump(const Duration(milliseconds: 50));
    await sliding.up();
    await tester.pump();
    expect(picks, [3]);
  });

  testWidgets('taps within 8 points of the last, within 0.75 s, keep its '
      'way', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Pages(picks: picks, start: 0)));
    final box = tester.getRect(find.byType(GlassPageControl));
    final now = pinDeviceTime(tester);
    Future<void> tap() async {
      final finger = await tester.createGesture();
      await finger.down(_dot(box, 2), timeStamp: now());
      await finger.up(timeStamp: now());
      await tester.pump(const Duration(milliseconds: 200));
    }

    for (var i = 0; i < 3; i++) {
      await tap();
    }
    expect(picks, [1, 2, 3]);
    await tester.pump(const Duration(milliseconds: 600));
    await tap();
    expect(picks, [1, 2, 3, 2]);
  });

  testWidgets('a scrub runs from the current dot whatever dot the finger '
      'rests on', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Pages(picks: picks)));
    final box = tester.getRect(find.byType(GlassPageControl));
    final finger = await tester.startGesture(_dot(box, 4));
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(-5, 0));
      await tester.pump(glassPumpStep);
    }
    await finger.up();
    await tester.pump();
    expect(picks, [1]);
  });

  testWidgets('a tap steps toward the side of the current dot it lands on, '
      'two pages toggle, and a mouse picks the dot under it', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(
      _app(GlassPageControl(count: 5, page: 0, onChanged: picks.add)),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(_dot(box, 1));
    await tester.pump();
    expect(picks, [1]);

    await tester.tapAt(_dot(box, 3), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(picks, [1, 3]);

    await tester.pumpWidget(
      _app(GlassPageControl(count: 2, page: 0, onChanged: picks.add)),
    );
    final two = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(two.centerLeft + const Offset(2, 0));
    await tester.pump();
    expect(picks, [1, 3, 1]);
  });

  testWidgets('without continuous interaction a moving finger only taps, '
      'at its release', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 5,
          page: 2,
          allowsContinuousInteraction: false,
          onChanged: picks.add,
        ),
      ),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    final gesture = await tester.startGesture(box.center);
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(5, 0));
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(picks, isEmpty);
    await gesture.up();
    await tester.pump();
    expect(picks, [3]);
  });

  testWidgets('its size by the count, and with hidesForSinglePage one page '
      'keeps its place, draws nothing and is not read', (tester) async {
    final five = GlassPageControl.sizeFor(5);
    expect(five.width, moreOrLessEquals(108.33, epsilon: 0.05));
    expect(five.height, 25.67);
    expect(
      GlassPageControl.sizeFor(1).width,
      moreOrLessEquals(37.67, epsilon: 0.05),
    );
    expect(
      GlassPageControl.sizeFor(3).width,
      moreOrLessEquals(73, epsilon: 0.05),
    );
    await tester.pumpWidget(
      _app(GlassPageControl(count: 5, page: 0, onChanged: (_) {})),
    );
    final drawn = tester.getSize(find.byType(GlassPageControl));
    expect(drawn.width, moreOrLessEquals(five.width));
    expect(drawn.height, five.height);

    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 1,
          page: 0,
          hidesForSinglePage: true,
          semanticLabel: 'Pages',
          onChanged: (_) {},
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(GlassPageControl)).width,
      moreOrLessEquals(GlassPageControl.sizeFor(1).width),
    );
    expect(find.byType(RawGlassPageControl), findsNothing);
    expect(find.bySemanticsLabel('Pages'), findsNothing);
    semantics.dispose();
  });

  testWidgets('keys and accessibility step; it reads as an adjustable value', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final picks = <int>[];
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 5,
          page: 2,
          onChanged: picks.add,
          focusNode: focus,
          semanticLabel: 'Pages',
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pages')),
      matchesSemantics(
        label: 'Pages',
        value: 'page 3 of 5',
        increasedValue: 'page 4 of 5',
        decreasedValue: 'page 2 of 5',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    tester.semantics.increase(find.semantics.byLabel('Pages'));
    expect(picks, [3, 1, 3]);
    semantics.dispose();
  });

  testWidgets('right to left the pages run from the right', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(
      _app(_Pages(picks: picks), direction: TextDirection.rtl),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(box.centerLeft + const Offset(6, 0));
    await tester.pump();
    expect(picks, [3]);
  });

  testWidgets('down or up a vertical control the pages run from the top or '
      'the bottom, 25.67 wide, and a tap steps toward its half', (
    tester,
  ) async {
    for (final (direction, first) in const [
      (AxisDirection.down, true),
      (AxisDirection.up, false),
    ]) {
      final picks = <int>[];
      GlassPageControlPose? pose;
      await tester.pumpWidget(
        _app(
          GlassPageControl(
            count: 5,
            page: 2,
            direction: direction,
            progress: 0.5,
            onChanged: picks.add,
            style: GlassPageControlStyle(
              builder: (context, details) {
                pose = details.pose.value;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(GlassPageControl));
      final across = GlassPageControl.sizeFor(5);
      expect(box.width, moreOrLessEquals(across.height, epsilon: 0.01));
      expect(pose!.direction, direction);
      final rects = pose!.indicators;
      expect(
        rects.every((r) => r.width <= r.height + 1e-9),
        isTrue,
      );
      expect(rects.first.center.dy < rects.last.center.dy, first);
      expect(rects.first.center.dx, moreOrLessEquals(box.width / 2));
      await tester.tapAt(box.bottomCenter - const Offset(0, 6));
      await tester.pump();
      expect(picks, [if (first) 3 else 1]);
    }
  });

  testWidgets('a progress that changes every frame keeps the same pose, '
      'which the look reads it beside', (tester) async {
    final poses = <ValueListenable<GlassPageControlPose>>[];
    final progresses = <double?>[];
    Widget control(double progress) => _app(
      GlassPageControl(
        count: 3,
        page: 1,
        progress: progress,
        onChanged: (_) {},
        style: GlassPageControlStyle(
          builder: (context, details) {
            poses.add(details.pose);
            progresses.add(details.progress);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    await tester.pumpWidget(control(0.2));
    await tester.pumpWidget(control(0.6));
    expect(identical(poses.first, poses.last), isTrue);
    expect(progresses.last, 0.6);
    expect(poses.last.value.progress, isNull);
  });

  testWidgets("its states are UIKit's interaction state: pressed under a "
      'finger, dragged too while it scrubs', (tester) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 5,
          page: 2,
          statesController: states,
          onChanged: (_) {},
        ),
      ),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    final finger = await tester.startGesture(box.center);
    await tester.pump(const Duration(milliseconds: 140));
    expect(states.value, contains(WidgetState.pressed));
    expect(states.value, isNot(contains(WidgetState.dragged)));
    await tester.pump(const Duration(milliseconds: 20));
    expect(
      states.value,
      containsAll([WidgetState.pressed, WidgetState.dragged]),
    );
    await finger.up();
    await tester.pump();
    expect(states.value, isNot(contains(WidgetState.pressed)));
    expect(states.value, isNot(contains(WidgetState.dragged)));
  });

  testWidgets('a direction across runs the pages that way whatever the '
      'reading direction', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 5,
          page: 2,
          direction: AxisDirection.right,
          onChanged: picks.add,
        ),
        direction: TextDirection.rtl,
      ),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(box.centerLeft + const Offset(6, 0));
    await tester.pump();
    expect(picks, [1]);
  });

  testWidgets('a control whose page does not follow returns to it; disabled '
      'it ignores taps', (tester) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Pages(picks: picks, accept: false)));
    final box = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(box.centerRight - const Offset(6, 0));
    await tester.pump();
    await tester.pump();
    await tester.tapAt(box.centerRight - const Offset(6, 0));
    await tester.pump();
    expect(picks, [3, 3]);

    await tester.pumpWidget(
      _app(const GlassPageControl(count: 5, page: 2, onChanged: null)),
    );
    await tester.tapAt(box.centerRight - const Offset(6, 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page the parent sets under the finger shows once the '
      'finger leaves', (tester) async {
    GlassPageControlDetails? seen;
    Widget raw(int page) => _app(
      RawGlassPageControl(
        count: 5,
        page: page,
        onChanged: (_) {},
        builder: (context, details) {
          seen = details;
          return const SizedBox.expand();
        },
      ),
    );
    await tester.pumpWidget(raw(0));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassPageControl)),
    );
    await tester.pump();
    await tester.pumpWidget(raw(3));
    await tester.pump();
    expect(seen!.pose.value.page, 0);
    await gesture.cancel();
    await tester.pump();
    await tester.pump();
    expect(seen!.pose.value.page, 3);
  });

  testWidgets('a page the app sets lights its dot', (tester) async {
    const boundary = Key('boundary');
    Widget at(int page) => _app(
      RepaintBoundary(
        key: boundary,
        child: GlassPageControl(count: 3, page: page, onChanged: (_) {}),
      ),
    );
    Future<int> litDot() async {
      final box = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundary),
      );
      final dots = Offset.zero & box.size;
      final pixels = (await tester.runAsync(() async {
        final image = await box.toImage();
        final data = (await image.toByteData())!;
        final width = image.width;
        image.dispose();
        return [
          for (var i = 0; i < 3; i++)
            data.getUint8(
              4 *
                      (_dot(dots, i).dy.floor() * width +
                          _dot(dots, i).dx.floor()) +
                  3,
            ),
        ];
      }))!;
      return pixels.indexOf(pixels.reduce(math.max));
    }

    await tester.pumpWidget(at(0));
    expect(await litDot(), 0);
    for (final page in [1, 2, 0]) {
      await tester.pumpWidget(at(page));
      await tester.pump(const Duration(milliseconds: 16));
      expect(await litDot(), page);
    }
  });

  testWidgets('a progress capsule widens the control by its extra width', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const GlassPageControl(count: 5, page: 0, onChanged: null)),
    );
    final plain = tester.getSize(find.byType(GlassPageControl)).width;
    await tester.pumpWidget(
      _app(
        const GlassPageControl(
          count: 5,
          page: 0,
          progress: 0.5,
          onChanged: null,
        ),
      ),
    );
    final withProgress = tester.getSize(find.byType(GlassPageControl)).width;
    expect(withProgress - plain, closeTo(27.33 - 9.67, 1e-9));
  });

  testWidgets('minimal drops the platter padding and height', (tester) async {
    Widget control(GlassPageControlBackground style, {int count = 5}) => _app(
      GlassPageControl(
        count: count,
        page: 0,
        backgroundStyle: style,
        onChanged: null,
      ),
    );
    Size size() => tester.getSize(find.byType(RawGlassPageControl));

    await tester.pumpWidget(control(GlassPageControlBackground.prominent));
    expect(size().width, closeTo(108.33, 0.03));
    expect(size().height, 25.67);
    await tester.pumpWidget(control(GlassPageControlBackground.minimal));
    expect(size().width, closeTo(5 * 9.67 + 4 * 8, 1e-9));
    expect(size().height, 9.67);
    await tester.pumpWidget(
      control(GlassPageControlBackground.minimal, count: 1),
    );
    expect(size(), const Size(9.67, 9.67));
  });

  testWidgets('a prominent platter and its dots take the measured colors', (
    tester,
  ) async {
    Future<void> pumpIn(Brightness brightness) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(platformBrightness: brightness),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: GlassPageControl(
              count: 3,
              page: 0,
              backgroundStyle: GlassPageControlBackground.prominent,
              onChanged: null,
            ),
          ),
        ),
      ),
    );
    final painter = find.descendant(
      of: find.byType(GlassPageControl),
      matching: find.byType(CustomPaint),
    );

    await pumpIn(Brightness.light);
    expect(
      painter.last,
      paints
        ..rrect(color: const Color(0xFFF5F6F5))
        ..rrect(color: const Color(0xFFFFFFFF))
        ..rrect(color: const Color(0x40000000)),
    );
    await pumpIn(Brightness.dark);
    expect(
      painter.last,
      paints
        ..rrect(color: const Color(0xFF1F201F))
        ..rrect(color: const Color(0xFFFFFFFF))
        ..rrect(color: const Color(0x40FFFFFF)),
    );
  });

  testWidgets('without a platter a tap on either half still steps toward it', (
    tester,
  ) async {
    final picks = <int>[];
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 5,
          page: 2,
          backgroundStyle: GlassPageControlBackground.minimal,
          onChanged: picks.add,
        ),
      ),
    );
    final box = tester.getRect(find.byType(GlassPageControl));
    await tester.tapAt(box.center + const Offset(4, 0));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tapAt(box.center - const Offset(4, 0));
    await tester.pump();
    expect(picks, [3, 1]);
  });

  testWidgets('a raw control builds its look from the pose, mirrored in a '
      'right-to-left context', (tester) async {
    GlassPageControlDetails? seen;
    Widget raw(TextDirection direction) => _app(
      RawGlassPageControl(
        count: 3,
        page: 0,
        onChanged: null,
        backgroundStyle: GlassPageControlBackground.prominent,
        builder: (context, details) {
          seen = details;
          return const SizedBox.expand();
        },
      ),
      direction: direction,
    );
    await tester.pumpWidget(raw(TextDirection.ltr));
    final box = tester.getSize(find.byType(RawGlassPageControl));
    final ltr = seen!.pose.value;
    expect(seen!.states, {WidgetState.disabled});
    expect(ltr.platter, 1);
    expect(ltr.indicators, hasLength(3));
    expect(ltr.indicators.first.center.dx, lessThan(box.width / 2));

    await tester.pumpWidget(raw(TextDirection.rtl));
    final rtl = seen!.pose.value;
    expect(rtl.indicators.first.center.dx, greaterThan(box.width / 2));
    expect(
      rtl.indicators.first.center.dx,
      closeTo(box.width - ltr.indicators.first.center.dx, 1e-9),
    );
  });

  testWidgets('under a WidgetsApp the value commands step it, mirrored in '
      'right to left; Page Up, Page Down, Space and Enter do nothing, and an '
      'app adds keys with Shortcuts', (tester) async {
    for (final direction in TextDirection.values) {
      final picks = <int>[];
      await tester.pumpWidget(
        _keyApp(
          Shortcuts(
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.keyN): AdjustValueIntent(
                ValueCommand.increase,
              ),
            },
            child: GlassPageControl(
              key: ValueKey(direction),
              count: 5,
              page: 2,
              onChanged: picks.add,
              autofocus: true,
            ),
          ),
          direction: direction,
        ),
      );
      await tester.pump();
      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.home,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.pageUp,
        LogicalKeyboardKey.pageDown,
        LogicalKeyboardKey.space,
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.keyN,
      ]) {
        await tester.sendKeyEvent(key);
      }
      final right = direction == TextDirection.ltr ? 3 : 1;
      expect(picks, [right, 3, 0, 4, 3], reason: '$direction');
    }
  });

  testWidgets('it reads as one adjustable value over its 44 point target', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final picks = <int>[];
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 3,
          page: 2,
          onChanged: picks.add,
          semanticLabel: 'Pages',
        ),
      ),
    );
    final size = tester.getSize(find.byType(RawGlassPageControl));
    final node = tester.getSemantics(find.bySemanticsLabel('Pages'));
    expect(node.rect.size, Size(size.width, 44));
    expect(node.rect.top, closeTo((size.height - 44) / 2, 1e-9));
    expect(
      node,
      matchesSemantics(
        label: 'Pages',
        textDirection: TextDirection.ltr,
        value: 'page 3 of 3',
        increasedValue: 'page 3 of 3',
        decreasedValue: 'page 2 of 3',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    tester.semantics.increase(find.semantics.byLabel('Pages'));
    tester.semantics.decrease(find.semantics.byLabel('Pages'));
    expect(picks, [1]);
    semantics.dispose();
  });

  testWidgets('a tap in the 44 point extension steps; one beyond does not', (
    tester,
  ) async {
    final picks = <int>[];
    await tester.pumpWidget(_app(_Pages(picks: picks)));
    final box = tester.getRect(find.byType(GlassPageControl));
    expect(box.height, lessThan(44));
    final above = box.centerRight + Offset(-6, -box.height / 2 - 2);
    await tester.tapAt(above);
    await tester.pump();
    expect(picks, [3]);
    await tester.tapAt(box.centerRight + const Offset(-6, 23));
    await tester.pump();
    expect(picks, [3]);
  });

  testWidgets('keys and accessibility play no haptic, nor does a scrub '
      'under a haptic scope that turns them off', (tester) async {
    final semantics = tester.ensureSemantics();
    final haptics = MotionHapticRecorder();
    await tester.pumpWidget(
      _keyApp(
        MotionHapticScope(
          player: haptics,
          enabled: false,
          child: GlassPageControl(
            count: 5,
            page: 2,
            onChanged: (_) {},
            autofocus: true,
            semanticLabel: 'Pages',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    tester.semantics.increase(find.semantics.byLabel('Pages'));
    final box = tester.getRect(find.byType(GlassPageControl));
    final gesture = await tester.startGesture(box.center);
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(5, 0));
      await tester.pump(const Duration(milliseconds: 25));
    }
    await gesture.up();
    await tester.pump();
    expect(haptics.events, isEmpty);
    semantics.dispose();
  });

  testWidgets('an app passes its own states controller, and the builder '
      'sees pressed', (tester) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    final seen = <Set<WidgetState>>[];
    await tester.pumpWidget(
      _app(
        RawGlassPageControl(
          count: 5,
          page: 2,
          onChanged: (_) {},
          statesController: states,
          builder: (context, details) {
            seen.add(details.states);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassPageControl)),
    );
    await tester.pump();
    expect(states.value, contains(WidgetState.pressed));
    expect(seen.last, contains(WidgetState.pressed));
    await gesture.up();
    await tester.pump();
    expect(states.value, isNot(contains(WidgetState.pressed)));
  });

  testWidgets('an app that passes the page back late sees the control '
      'return, then follow', (tester) async {
    var page = 2;
    late StateSetter set;
    GlassPageControlPose? pose;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return RawGlassPageControl(
              count: 5,
              page: page,
              onChanged: (_) {},
              builder: (context, details) {
                return ValueListenableBuilder(
                  valueListenable: details.pose,
                  builder: (context, value, _) {
                    pose = value;
                    return const SizedBox.expand();
                  },
                );
              },
            );
          },
        ),
      ),
    );
    final box = tester.getRect(find.byType(RawGlassPageControl));
    await tester.tapAt(box.centerRight - const Offset(6, 0));
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(pose!.page, 2);
    set(() => page = 3);
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(pose!.page, 3);
  });

  testWidgets('a change raised while the framework builds does not throw '
      'and reaches the app in the next frame', (tester) async {
    var page = 2;
    var raise = false;
    late StateSetter rebuild;
    late PageControlMotion motion;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return LayoutBuilder(
              builder: (context, constraints) {
                if (raise) {
                  raise = false;
                  motion.pointerUp(motion.clock.now, 1000);
                }
                return RawGlassPageControl(
                  count: 5,
                  page: page,
                  onChanged: (next) => setState(() => page = next),
                  builder: (context, details) => const SizedBox.expand(),
                );
              },
            );
          },
        ),
      ),
    );
    motion =
        tester
                .widget<MotionScope>(
                  find.descendant(
                    of: find.byType(RawGlassPageControl),
                    matching: find.byType(MotionScope),
                  ),
                )
                .motion
            as PageControlMotion;
    motion.pointerDown(motion.clock.now, 1000);
    rebuild(() => raise = true);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(page, 2);
    await tester.pump(glassPumpStep);
    expect(page, 3);
    expect(motion.page, 3);
  });

  testWidgets('a control of 12 pages stands 8 slots wide on page 9, the '
      "current one a progress capsule with a pager's progress", (tester) async {
    for (final progress in [null, 9.0, 9.4]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: GlassPageControl(
              count: 12,
              page: 9,
              progress: progress,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(GlassPageControl)).width,
        moreOrLessEquals(
          progress == null ? 161.33 : 161.33 + 27.33 - 9.67,
          epsilon: 0.05,
        ),
      );
    }
  });

  testWidgets('a finger that jumps pages walks them with no event of its own, '
      'each page and haptic at its own time, however late the frame', (
    tester,
  ) async {
    for (final frames in [
      const [30, 70, 150],
      const [300],
    ]) {
      final haptics = MotionHapticRecorder();
      final picks = <int>[];
      GlassPageControlPose? pose;
      var page = 2;
      await tester.pumpWidget(
        MotionHapticScope(
          player: haptics,
          child: _app(
            StatefulBuilder(
              builder: (context, setState) => GlassPageControl(
                count: 5,
                page: page,
                onChanged: (next) {
                  picks.add(next);
                  setState(() => page = next);
                },
                style: GlassPageControlStyle(
                  builder: (context, details) => ValueListenableBuilder(
                    valueListenable: details.pose,
                    builder: (context, value, _) {
                      pose = value;
                      return const SizedBox.expand();
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(GlassPageControl));
      final now = pinDeviceTime(tester);
      final finger = await tester.createGesture();
      await finger.down(_dot(box, 2), timeStamp: now());
      await tester.pump(const Duration(milliseconds: 200));
      await finger.moveTo(
        _dot(box, 4) + const Offset(60, 0),
        timeStamp: now(),
      );
      await tester.pump();
      expect(picks, isEmpty);
      final seen = <List<int>>[];
      for (final ms in frames) {
        await tester.pump(Duration(milliseconds: ms));
        seen.add([...picks]);
      }
      expect(pose!.page, 4);
      if (frames.length == 1) {
        expect(seen, [
          [3, 4],
        ]);
      } else {
        expect(seen, [
          <int>[],
          [3],
          [3, 4],
        ]);
        expect(haptics.played, hasLength(2));
      }
      await finger.up(timeStamp: now());
      await tester.pump(const Duration(milliseconds: 500));
      expect(picks, [3, 4]);
      await tester.pumpWidget(const SizedBox());
    }
  });

  Widget atStart(Widget control) => MediaQuery(
    data: const MediaQueryData(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Align(alignment: Alignment.centerLeft, child: control),
    ),
  );

  testWidgets('a count that changes under a scrubbing finger keeps the scrub '
      'going', (tester) async {
    final picks = <int>[];
    Widget control(int count) => atStart(
      GlassPageControl(count: count, page: 2, onChanged: picks.add),
    );
    await tester.pumpWidget(control(5));
    final box = tester.getRect(find.byType(GlassPageControl));
    final finger = await tester.startGesture(_dot(box, 2));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(control(7));
    await finger.moveBy(const Offset(12, 0));
    await tester.pump();
    expect(picks, [3]);
    await tester.pumpWidget(control(3));
    await finger.moveBy(const Offset(-24, 0));
    await tester.pump();
    expect(picks, [3, 1]);
    await finger.up();
    await tester.pump();
    expect(picks, [3, 1]);
  });

  testWidgets('a progress that comes and goes under a scrubbing finger widens '
      'the current indicator at once and keeps the scrub going', (
    tester,
  ) async {
    final picks = <int>[];
    Widget control(double? progress) => atStart(
      GlassPageControl(
        count: 5,
        page: 2,
        progress: progress,
        onChanged: picks.add,
      ),
    );
    await tester.pumpWidget(control(null));
    final plain = tester.getSize(find.byType(GlassPageControl)).width;
    final box = tester.getRect(find.byType(GlassPageControl));
    final finger = await tester.startGesture(_dot(box, 2));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(control(0.5));
    expect(
      tester.getSize(find.byType(GlassPageControl)).width,
      moreOrLessEquals(plain + 27.33 - 9.67, epsilon: 1e-9),
    );
    await finger.moveBy(const Offset(21, 0));
    await tester.pump();
    expect(picks, [3]);
    await finger.up();
    await tester.pump();
    expect(picks, [3]);
  });

  testWidgets('semanticFormatterCallback reads the value', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        GlassPageControl(
          count: 5,
          page: 2,
          onChanged: (_) {},
          semanticLabel: 'Pages',
          semanticFormatterCallback: (page, count) => '$page / $count',
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pages')),
      matchesSemantics(
        label: 'Pages',
        value: '3 / 5',
        increasedValue: '4 / 5',
        decreasedValue: '2 / 5',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        hasFocusAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    semantics.dispose();
  });
}
