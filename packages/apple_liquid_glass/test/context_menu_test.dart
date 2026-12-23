import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'menu/menu_stage.dart';
import 'motion/fixtures/resolve_rounds.dart';
import 'presentations/support.dart';

const _held = Key('held');

Widget _app({
  required List<String> log,
  WidgetBuilder? previewBuilder,
  VoidCallback? onTap,
  Widget? held,
  Alignment alignment = const Alignment(0, -0.5),
  GlassMenuOrder order = GlassMenuOrder.automatic,
  VoidCallback? onOpen,
  VoidCallback? onClose,
  WidgetStatesController? statesController,
  FocusNode? focusNode,
  ValueNotifier<int>? tick,
}) => GlassTestApp(
  home: ColoredBox(
    color: const Color(0xFFF2F2F7),
    child: _ticking(
      tick,
      Align(
        alignment: alignment,
        child: GlassContextMenu(
          previewBuilder: previewBuilder,
          order: order,
          onOpen: onOpen,
          onClose: onClose,
          statesController: statesController,
          focusNode: focusNode,
          menuChildren: [
            for (final title in ['Copy', 'Share', 'Delete'])
              GlassMenuItem(title: title, onPressed: () => log.add(title)),
          ],
          child:
              held ??
              GestureDetector(
                onTap: onTap,
                child: const SizedBox(
                  key: _held,
                  width: 120,
                  height: 80,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
        ),
      ),
    ),
  ),
);

Widget _ticking(ValueNotifier<int>? tick, Widget child) =>
    tick == null ? child : withRepaintTick(tick, child);

void main() {
  testWidgets('a list row under the menu carries its actions and the long '
      'press that opens it on the node a screen reader reads', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Center(
            child: GlassContextMenu(
              menuChildren: [
                GlassMenuItem(
                  title: 'Water',
                  onPressed: () => log.add('Water'),
                ),
              ],
              child: GlassListSection(
                children: [
                  GlassListRow(title: const Text('Fern'), onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final node = tester.getSemantics(find.text('Fern'));
    final data = node.getSemanticsData();
    final ids = data.customSemanticsActionIds ?? [];
    expect(
      [for (final id in ids) CustomSemanticsAction.getAction(id)!.label],
      ['Water'],
    );
    expect(data.hasAction(SemanticsAction.longPress), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.customAction, ids.first);
    await tester.pump();
    expect(log, ['Water']);
    semantics.dispose();
  });

  testWidgets("screen readers find the menu's items on the held widget as "
      'custom actions that run them without opening the menu', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final node = tester.getSemantics(find.byKey(_held));
    final ids = node.getSemanticsData().customSemanticsActionIds ?? [];
    final labels = [
      for (final id in ids) CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(labels, ['Copy', 'Share', 'Delete']);
    node.owner!.performAction(node.id, SemanticsAction.customAction, ids[1]);
    await tester.pump();
    expect(log, ['Share']);
    expect(find.text('Copy'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a hold grows the view, then opens the menu beside its lifted '
      'preview; let go there, the menu stays open', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final rest = tester.getRect(find.byKey(_held));
    final gesture = await tester.startGesture(rest.center);
    await tester.pumpMotionFrames(20);
    expect(tester.getRect(find.byKey(_held)).width, greaterThan(rest.width));
    expect(find.text('Copy'), findsNothing);
    await tester.pumpMotionFrames(40);
    expect(find.text('Copy'), findsOneWidget);
    await gesture.up();
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    final preview = tester.getRect(find.byKey(_held).last);
    expect(preview.width, closeTo(120 * 1.15, 0.5));
    final copy = tester.getRect(find.text('Copy'));
    expect(copy.top, greaterThan(preview.bottom));
    await tester.tapAt(tester.getCenter(find.text('Share')));
    await tester.settleMotion();
    expect(log, ['Share']);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('a menu above its preview keeps its rows in order; a '
      'priority order puts the first next to the preview', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final (order, reversed) in [
      (GlassMenuOrder.automatic, false),
      (GlassMenuOrder.priority, true),
    ]) {
      await tester.pumpWidget(
        _app(log: [], alignment: const Alignment(0, 0.8), order: order),
      );
      await tester.openGlassContextMenu(find.byKey(_held));
      final preview = tester.getRect(find.byKey(_held).last);
      final copy = tester.getRect(find.text('Copy'));
      final share = tester.getRect(find.text('Share'));
      expect(copy.bottom, lessThan(preview.top));
      expect(copy.top > share.top, reversed, reason: order.name);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settleMotion();
    }
  });

  testWidgets('under Reduce Motion the held view keeps its size until the '
      'menu opens', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(log: []),
      ),
    );
    final rest = tester.getRect(find.byKey(_held));
    final gesture = await tester.startGesture(rest.center);
    await tester.pumpMotionFrames(40);
    expect(find.text('Copy'), findsNothing);
    expect(tester.getRect(find.byKey(_held)), rest);
    await tester.pumpMotionFrames(20);
    expect(find.text('Copy'), findsOneWidget);
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('under Reduce Motion the held view stays in place under the '
      'open menu, which closes at its size, fading and sliding toward the '
      'preview', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(log: []),
      ),
    );
    await tester.openGlassContextMenu(find.byKey(_held));
    expect(_heldHidden(tester), isFalse);
    final rest = menuPanels(tester).firstOrNull!.rect!;
    final preview = tester.getRect(find.byKey(_held).last);
    final toward = rest.center.dy < preview.center.dy ? 1.0 : -1.0;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    final slides = <double>[];
    final opacities = <double>[];
    for (var i = 0; i < 120; i++) {
      await tester.pump(glassPumpStep);
      final frame = menuPanels(tester).firstOrNull;
      if (frame == null) break;
      final rect = frame.rect!;
      expect(rect.width, closeTo(rest.width, 1e-6));
      expect(rect.height, closeTo(rest.height, 1e-6));
      expect(rect.left, closeTo(rest.left, 1e-6));
      slides.add((rect.top - rest.top) * toward);
      opacities.add(frame.opacity);
      expect(slides.last, closeTo(23.4 * (1 - frame.opacity), 1e-6));
    }
    expect(menuPanels(tester).firstOrNull, isNull);
    expect(slides.length, greaterThan(10));
    for (var i = 1; i < opacities.length; i++) {
      expect(opacities[i], lessThanOrEqualTo(opacities[i - 1]));
    }
    expect(slides.last, greaterThan(20));
  });

  testWidgets('a menu that closes as a scroll moves its view lands its '
      'preview on the view where it stands', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassScope(child: child!),
        home: ListView(
          controller: scroll,
          children: [
            const SizedBox(height: 300),
            Center(
              child: GlassContextMenu(
                menuChildren: [
                  for (final title in ['Copy', 'Share'])
                    GlassMenuItem(title: title, onPressed: () {}),
                ],
                child: const SizedBox(
                  key: _held,
                  width: 200,
                  height: 60,
                  child: ColoredBox(color: Color(0xFF3478F6)),
                ),
              ),
            ),
            const SizedBox(height: 3000),
          ],
        ),
      ),
    );
    await tester.openGlassContextMenu(find.byKey(_held));
    await tester.settleMotion();
    await tester.tapAt(const Offset(4, 4));
    Rect? preview;
    Rect? view;
    for (var i = 1; i <= 60; i++) {
      scroll.jumpTo(i * 6.0);
      await tester.pump(const Duration(milliseconds: 16));
      final motion = menuLayerMotion(tester);
      if (motion == null) break;
      view = tester.getRect(find.byKey(_held).first);
      expect(
        motion.source.shape,
        rectMoreOrLessEquals(view, epsilon: 1e-6),
        reason: 'frame $i',
      );
      preview = tester.getRect(find.byKey(_held).last);
    }
    expect(preview, rectMoreOrLessEquals(view!, epsilon: 0.5));
  });

  testWidgets('onOpen and onClose bracket the menu, and a menu that goes '
      'with its anchor reports it closed', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final calls = <String>[];
    Widget app() => _app(
      log: [],
      onOpen: () => calls.add('open'),
      onClose: () => calls.add('close'),
    );
    await tester.pumpWidget(app());
    await tester.openGlassContextMenu(find.byKey(_held));
    expect(calls, ['open']);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(calls, ['open', 'close']);
    await tester.openGlassContextMenu(find.byKey(_held));
    expect(calls, ['open', 'close', 'open']);
    await tester.pumpWidget(const SizedBox());
    expect(calls, ['open', 'close', 'open', 'close']);
  });

  testWidgets('a held finger slides onto a row and chooses it on release', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_held)),
    );
    await tester.pumpMotionFrames(60);
    await gesture.moveTo(tester.getCenter(find.text('Delete')));
    await tester.pumpMotionFrames(2);
    await gesture.up();
    await tester.settleMotion();
    expect(log, ['Delete']);
  });

  testWidgets('a finger that still holds circles the preview: the menu stays '
      'where it is, unlit, while the preview gives a little', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final held = tester.getCenter(find.byKey(_held));
    final gesture = await tester.startGesture(held);
    await tester.pumpMotionFrames(200);
    final menu = menuPanels(tester).firstOrNull!.rect;
    final copy = tester.getRect(find.text('Copy'));
    final preview = tester.getRect(find.byKey(_held).last);
    var pulled = 0.0;
    for (var i = 0; i < 90; i++) {
      await gesture.moveTo(held + Offset.fromDirection(i * math.pi / 30, 50));
      await tester.pump(glassPumpStep);
      final frame = menuPanels(tester).firstOrNull!;
      expect(frame.rect, rectMoreOrLessEquals(menu!, epsilon: 1e-6));
      expect(frame.glow, isNull);
      expect(tester.getRect(find.text('Copy')), copy);
      final now = tester.getRect(find.byKey(_held).last);
      expect(now.size, within(distance: 1e-6, from: preview.size));
      expect(now.top, lessThan(preview.top + 0.1), reason: 'toward the menu');
      pulled = math.max(pulled, (now.center - preview.center).distance);
    }
    expect(pulled, inInclusiveRange(2, 12));
    await gesture.up();
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(_held).last),
      rectMoreOrLessEquals(preview, epsilon: 0.1),
    );
    expect(find.text('Copy'), findsOneWidget);
    expect(log, isEmpty);
  });

  testWidgets('a new finger drags the open preview without closing the menu '
      'and chooses the row it slides onto; a tap there closes it', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    await tester.openGlassContextMenu(find.byKey(_held));
    final preview = tester.getRect(find.byKey(_held).last);
    var drag = await tester.startGesture(preview.center);
    for (var i = 1; i <= 20; i++) {
      await drag.moveTo(preview.center - Offset(0, i * 5));
      await tester.pump(glassPumpStep);
    }
    expect(
      tester.getRect(find.byKey(_held).last).top,
      lessThan(preview.top - 3),
    );
    await drag.up();
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);

    await tester.tapAt(preview.center);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);

    await tester.openGlassContextMenu(find.byKey(_held));
    final share = tester.getCenter(find.text('Share'));
    drag = await tester.startGesture(preview.center);
    for (var i = 1; i <= 20; i++) {
      await drag.moveTo(Offset.lerp(preview.center, share, i / 20)!);
      await tester.pump(glassPumpStep);
    }
    await drag.up();
    await tester.settleMotion();
    expect(log, ['Share']);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('a finger on the menu outlasts a frame that jumps the clock '
      'far from zero, and chooses its row on release', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_held)),
    );
    await tester.pumpMotionFrames(60);
    await gesture.moveTo(tester.getCenter(find.text('Share')));
    await tester.pumpMotionFrames(2);
    await gesture.moveBy(const Offset(0, 6));
    await tester.pump(const Duration(seconds: 1000000000));
    await gesture.moveBy(const Offset(0, 6));
    await tester.pumpMotionFrames(10);
    await gesture.moveTo(tester.getCenter(find.text('Delete')));
    await tester.pumpMotionFrames(10);
    await gesture.up();
    await tester.settleMotion();
    expect(log, ['Delete']);
  });

  testWidgets('a tap reaches the view; a finger that moves before the commit '
      'drops the hold', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    var taps = 0;
    await tester.pumpWidget(_app(log: log, onTap: () => taps++));
    await tester.tap(find.byKey(_held));
    await tester.settleMotion();
    expect(taps, 1);
    expect(find.text('Copy'), findsNothing);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_held)),
    );
    await tester.pumpMotionFrames(10);
    await gesture.moveBy(const Offset(0, 40));
    await tester.pumpMotionFrames(60);
    expect(find.text('Copy'), findsNothing);
    await gesture.up();
  });

  testWidgets('the hold drops past the touch slop and holds within it', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<bool> opensAfterMoving(double distance) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(log: []));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_held)),
      );
      await tester.pumpMotionFrames(10);
      await gesture.moveBy(Offset(0, distance));
      await tester.pumpMotionFrames(60);
      final opened = find.text('Copy').evaluate().isNotEmpty;
      await gesture.up();
      await tester.settleMotion();
      return opened;
    }

    expect(await opensAfterMoving(24), isFalse);
    tester.view.gestureSettings = const ui.GestureSettings(
      physicalTouchSlop: 30 * 3,
    );
    expect(await opensAfterMoving(24), isTrue);
  });

  testWidgets('Escape closes the menu and the preview lands home', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(log: <String>[]));
    final rest = tester.getRect(find.byKey(_held));
    await tester.openGlassContextMenu(find.byKey(_held));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(await tester.settleMotion(), lessThan(90));
    expect(find.text('Copy'), findsNothing);
    expect(tester.getRect(find.byKey(_held)), rest);
  });

  testWidgets('a preview builder draws the open preview', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        log: <String>[],
        previewBuilder: (context) => const Text('Preview'),
      ),
    );
    await tester.openGlassContextMenu(find.byKey(_held));
    expect(find.text('Preview'), findsOneWidget);
  });

  testWidgets('the glass comes in with the opening menu and is gone before a '
      'closing one leaves', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(log: <String>[]));
    final rest = tester.getRect(find.byKey(_held));
    final gesture = await tester.startGesture(rest.center);
    final opening = <double>[0];
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      if (menuPanels(tester).firstOrNull case final frame?) {
        opening.add(frame.opacity);
      }
    }
    expect(opening[1], lessThan(0.1));
    for (var i = 1; i < opening.length; i++) {
      if (opening[i - 1] == 1) break;
      expect(opening[i], greaterThan(opening[i - 1]));
    }
    await gesture.up();
    await tester.settleMotion();
    expect(menuPanels(tester).firstOrNull!.opacity, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    final closing = <double>[];
    for (var i = 0; i < 120; i++) {
      await tester.pump(glassPumpStep);
      final frame = menuPanels(tester).firstOrNull;
      if (frame == null) break;
      closing.add(frame.opacity);
    }
    expect(menuPanels(tester).firstOrNull, isNull);
    for (var i = 1; i < closing.length; i++) {
      expect(closing[i], lessThanOrEqualTo(closing[i - 1] + 1e-9));
    }
    expect(closing.last, lessThan(0.02));
  });

  for (final (name, press) in <(String, Future<void> Function(WidgetTester))>[
    (
      'the context menu key',
      (tester) => tester.sendKeyEvent(LogicalKeyboardKey.contextMenu),
    ),
    (
      'Shift+F10',
      (tester) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.f10);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      },
    ),
  ]) {
    testWidgets('$name on the focused view opens the menu beside its lifted '
        'preview', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(_app(log: <String>[]));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await press(tester);
      await tester.settleMotion();
      expect(find.text('Copy'), findsOneWidget);
      final held = tester.getRect(find.byKey(_held).first);
      expect(tester.getRect(find.text('Copy')).top, greaterThan(held.top));
    });
  }

  testWidgets("an app's states controller keeps the states it sets through a "
      "hover and a hold, and an app's focus node is the Tab stop where the "
      'context menu key opens the menu', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final states = WidgetStatesController({WidgetState.selected});
    final focus = FocusNode(debugLabel: 'app');
    addTearDown(states.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(log: <String>[], statesController: states, focusNode: focus),
    );
    Set<WidgetState> shown() => tester
        .widget<GlassHighlightPaint>(find.byType(GlassHighlightPaint))
        .states!
        .value;
    final center = tester.getCenter(find.byKey(_held));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: center);
    addTearDown(mouse.removePointer);
    await tester.pump();
    expect(states.value, {WidgetState.selected, WidgetState.hovered});
    expect(shown(), {WidgetState.selected, WidgetState.hovered});
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(states.value, {WidgetState.selected});

    final finger = await tester.startGesture(center);
    await tester.pumpMotionFrames(20);
    expect(states.value, contains(WidgetState.selected));
    expect(shown(), contains(WidgetState.selected));
    await finger.cancel();
    await tester.pumpMotionFrames(30);
    expect(states.value, {WidgetState.selected});

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, same(focus));
    expect(states.value, {WidgetState.selected, WidgetState.focused});
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('a view with no Tab stop inside is the one stop', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(log: <String>[]));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final first = FocusManager.instance.primaryFocus!;
    expect(
      find.descendant(
        of: find.byType(GlassContextMenu),
        matching: find.ancestor(
          of: find.byKey(_held),
          matching: find.byElementPredicate(
            (element) => identical(element, first.context),
          ),
        ),
      ),
      findsOneWidget,
      reason: "the menu's own stop, around the view it holds",
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, same(first));
  });

  testWidgets('a row under the menu is the one Tab stop: Enter presses it, '
      'the menu key opens the menu, and only the row shows the focus', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        log: log,
        held: SizedBox(
          width: 360,
          child: GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Row'),
                onPressed: () => log.add('row'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final first = FocusManager.instance.primaryFocus;
    expect(
      find.descendant(
        of: find.byType(GlassListRow),
        matching: find.byWidgetPredicate(
          (widget) => widget is Focus && widget.focusNode == first,
        ),
      ),
      findsOneWidget,
    );
    final anchor = tester.widget<GlassHighlightPaint>(
      find
          .ancestor(
            of: find.byType(GlassListRow),
            matching: find.byType(GlassHighlightPaint),
          )
          .last,
    );
    expect(anchor.states!.value, isNot(contains(WidgetState.focused)));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(find.text('Row')));
    await tester.pump();
    expect(anchor.states!.value, isNot(contains(WidgetState.hovered)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, same(first));

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpMotionFrames(30);
    expect(log, ['row']);
    expect(find.text('Copy'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('a secondary click opens the menu alone at the pointer, at '
      'once: the view stays in place, with no preview and no dim', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(log: log));
    final rest = tester.getRect(find.byKey(_held));
    final click = rest.topLeft + const Offset(20, 10);
    await _secondaryClick(tester, click);
    await tester.pump();
    expect(_heldHidden(tester), isFalse);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.byKey(_held), findsOneWidget);
    expect(tester.getRect(find.byKey(_held)), rest);
    expect(_heldHidden(tester), isFalse);
    expect(pageDim(tester), 0);
    final menu = menuPanels(tester).firstOrNull!.rect!;
    expect(menu.top, closeTo(click.dy + 16, 0.5));
    expect(menu.center.dx, closeTo(click.dx, 0.5));

    await tester.tap(find.text('Share'));
    await tester.settleMotion();
    expect(log, ['Share']);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('a hold after a secondary click opens the menu beside its '
      'preview again, and a click after a hold at the pointer', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(log: <String>[]));
    final rest = tester.getRect(find.byKey(_held));
    await _secondaryClick(tester, rest.center);
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);

    await tester.openGlassContextMenu(find.byKey(_held));
    expect(find.text('Copy'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(_held).last).width,
      closeTo(120 * 1.15, 0.5),
    );
    expect(pageDim(tester), closeTo(0.2, 1e-6));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();

    final click = rest.bottomRight - const Offset(10, 10);
    await _secondaryClick(tester, click);
    await tester.settleMotion();
    expect(find.byKey(_held), findsOneWidget);
    expect(pageDim(tester), 0);
    expect(
      menuPanels(tester).firstOrNull!.rect!.top,
      closeTo(click.dy + 16, 0.5),
    );
  });

  testWidgets('an open context menu at rest runs no resolve round in frames '
      'drawn for something else', (tester) async {
    final tick = ValueNotifier(0);
    addTearDown(tick.dispose);
    await tester.pumpWidget(_app(log: [], tick: tick));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_held)),
    );
    await tester.pumpMotionFrames(60);
    await gesture.up();
    await tester.settleMotion();
    expect(menuLayerMotion(tester)!.isOpen, isTrue);

    expect(
      await viewFlushesPerFrame(
        tester,
        frames: 4,
        frame: () => frameDrivenElsewhere(tester),
      ),
      [1, 1, 1, 1],
      reason: 'frames driven elsewhere',
    );
    expect(
      await viewFlushesPerFrame(
        tester,
        frames: 4,
        frame: () {
          tick.value++;
          return tester.pump(const Duration(milliseconds: 16));
        },
      ),
      [1, 1, 1, 1],
      reason: 'another repaint boundary repaints',
    );
  });

  testWidgets('a row whose menu deletes it still tells the app the menu '
      'closed', (tester) async {
    var deleted = false;
    var closes = 0;
    await tester.pumpWidget(
      GlassTestApp(
        home: StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              const SizedBox(height: 200),
              Text('closed $closes'),
              if (!deleted)
                GlassContextMenu(
                  onClose: () => setState(() => closes++),
                  menuChildren: [
                    GlassMenuItem(
                      title: 'Delete',
                      onPressed: () => setState(() => deleted = true),
                    ),
                  ],
                  child: const SizedBox(
                    width: 200,
                    height: 60,
                    child: Text('Row'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.longPress(find.text('Row'));
    await tester.settleMotion();
    await tester.tap(find.text('Delete'));
    await tester.settleMotion();
    expect(tester.takeException(), isNull);
    expect(find.text('Row'), findsNothing);
    expect(find.text('closed 1'), findsOneWidget);
  });
}

Future<void> _secondaryClick(WidgetTester tester, Offset position) async {
  final mouse = await tester.startGesture(
    position,
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );
  await mouse.up();
  await mouse.removePointer();
}

// Whether a presentation hides the held view where it rests.
bool _heldHidden(WidgetTester tester) => tester
    .widget<MotionSourceBox>(
      find.ancestor(
        of: find.byKey(_held).first,
        matching: find.byType(MotionSourceBox),
      ),
    )
    .source
    .isHidden;
