import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';
import 'fixtures/stamps.dart';

final _haptics = MotionHapticRecorder();

Widget _app(Widget child) => MotionHapticScope(
  player: _haptics,
  child: Directionality(textDirection: TextDirection.ltr, child: child),
);

Widget _widgetsApp(Widget child) => MotionHapticScope(
  player: _haptics,
  child: WidgetsApp(
    color: const Color(0xFF000000),
    builder: (context, _) => Center(child: child),
  ),
);

Widget _list(Widget item) => _app(
  ListView(
    children: [
      const SizedBox(height: 100),
      SizedBox(height: 60, child: item),
      const SizedBox(height: 2000),
    ],
  ),
);

void main() {
  setUp(_haptics.clear);

  testWidgets('a press activates on release with its states and haptic', (
    tester,
  ) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    var presses = 0;
    await tester.pumpWidget(
      _app(
        Center(
          child: _Pressable(
            onPressed: () => presses++,
            haptic: MotionHaptic.lightImpact,
            statesController: states,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(_Pressable)),
    );
    await tester.pump(frame);
    expect(states.value, contains(WidgetState.pressed));
    await gesture.up();
    await tester.pump(frame);
    expect(presses, 1);
    expect(states.value, isNot(contains(WidgetState.pressed)));
    expect(_haptics.played, [MotionHaptic.lightImpact]);
  });

  testWidgets('a region whose interactions gain a long press, or that is '
      'disabled, is described again in that frame', (tester) async {
    final handle = tester.ensureSemantics();
    Widget region(List<Interaction> interactions, {bool enabled = true}) =>
        _app(
          Center(
            child: Semantics(
              container: true,
              label: 'card',
              child: InputRegion(
                interactions: interactions,
                enabled: enabled,
                child: const SizedBox(width: 80, height: 40),
              ),
            ),
          ),
        );
    SemanticsData card() =>
        tester.getSemantics(find.byType(InputRegion)).getSemanticsData();
    final drag = DragInteraction();
    await tester.pumpWidget(region([drag]));
    expect(card().hasAction(SemanticsAction.longPress), isFalse);
    final long = LongPressInteraction();
    await tester.pumpWidget(region([drag, long]));
    expect(card().hasAction(SemanticsAction.longPress), isTrue);
    await tester.pumpWidget(region([drag, long], enabled: false));
    expect(card().hasAction(SemanticsAction.longPress), isFalse);
    handle.dispose();
  });

  testWidgets('a states controller its owner disposed as it swapped it '
      'takes nothing more', (tester) async {
    final first = WidgetStatesController();
    final second = WidgetStatesController();
    addTearDown(second.dispose);
    Widget region(WidgetStatesController states) => _app(
      Center(
        child: InputRegion(
          interactions: [PressInteraction()],
          statesController: states,
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    await tester.pumpWidget(region(first));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(InputRegion)),
    );
    await tester.pump();
    first.dispose();
    await tester.pumpWidget(region(second));
    expect(tester.takeException(), isNull);
    await gesture.up();
  });

  testWidgets('in a scroll view a held press highlights after 0.15 s', (
    tester,
  ) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _list(
        _Pressable(
          onPressed: () {},
          statesController: states,
          child: const SizedBox.expand(),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(_Pressable)),
    );
    // A test's frame clock and engine clock disagree, so the motion clock
    // starts counting at the first frame after the touch.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(states.value, isNot(contains(WidgetState.pressed)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(states.value, contains(WidgetState.pressed));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a quick swipe scrolls the list and never presses', (
    tester,
  ) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    var presses = 0;
    final pressed = <bool>[];
    states.addListener(
      () => pressed.add(states.value.contains(WidgetState.pressed)),
    );
    await tester.pumpWidget(
      _list(
        _Pressable(
          onPressed: () => presses++,
          statesController: states,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.drag(find.byType(_Pressable), const Offset(0, -200));
    await tester.pumpAndSettle();
    final list = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(list.position.pixels, greaterThan(0));
    expect(presses, 0);
    expect(pressed, isNot(contains(true)));
  });

  testWidgets('a region nothing in takes never blocks a scroll', (
    tester,
  ) async {
    await tester.pumpWidget(
      _list(const InputRegion(interactions: [], child: SizedBox.expand())),
    );
    final before = tester.getTopLeft(find.byType(InputRegion)).dy;
    await tester.drag(find.byType(InputRegion), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(InputRegion)).dy, lessThan(before));
  });

  testWidgets("a drag ends with the pan's velocity: a fifth of its last "
      'move and four fifths of the one before, the lift adding none', (
    tester,
  ) async {
    DragInteractionDetails? end;
    await tester.pumpWidget(
      _app(
        Center(
          child: InputRegion(
            interactions: [
              DragInteraction(
                axis: Axis.horizontal,
                onEnd: (details) => end = details,
              ),
            ],
            child: const SizedBox(width: 300, height: 100),
          ),
        ),
      ),
    );
    final start = tester.getCenter(find.byType(InputRegion));
    final gesture = await tester.createGesture();
    await gesture.down(start);
    var x = 0.0;
    for (var i = 1; i <= 6; i++) {
      // 12 points a move, 20 in the last: 1500 then 2500 points a second.
      x += i == 6 ? 20 : 12;
      await gesture.moveTo(
        start + Offset(x, 0),
        timeStamp: Duration(milliseconds: 8 * i),
      );
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up(timeStamp: const Duration(milliseconds: 52));
    await tester.pump(frame);
    expect(end, isNotNull);
    expect(end!.velocity.dx, closeTo(0.2 * 2500 + 0.8 * 1500, 1e-6));
  });

  testWidgets('a drag released after its finger stopped ends at the speed '
      'of its last moves and says it held still', (tester) async {
    DragInteractionDetails? end;
    await tester.pumpWidget(
      _app(
        Center(
          child: InputRegion(
            interactions: [
              DragInteraction(
                axis: Axis.horizontal,
                onEnd: (details) => end = details,
              ),
            ],
            child: const SizedBox(width: 300, height: 100),
          ),
        ),
      ),
    );
    final start = tester.getCenter(find.byType(InputRegion));
    final gesture = await tester.createGesture();
    await gesture.down(start);
    for (var i = 1; i <= 6; i++) {
      final time = Duration(milliseconds: 8 * i);
      await gesture.moveTo(start + Offset(12.0 * i, 0), timeStamp: time);
      await tester.pump(const Duration(milliseconds: 8));
    }
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up(timeStamp: const Duration(milliseconds: 148));
    await tester.pump(frame);
    expect(end, isNotNull);
    expect(end!.velocity.dx, closeTo(1500, 1e-6));
    expect(end!.heldStill, isTrue);
  });

  testWidgets('a long press does not press as well', (tester) async {
    final heard = <String>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: _Pressable(
            onPressed: () => heard.add('press'),
            onLongPress: () => heard.add('long'),
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(_Pressable)),
    );
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      await tester.pump(frame);
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(heard, ['long']);
  });

  testWidgets('a pressable without onPressed is disabled', (tester) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(
      _app(
        _Pressable(
          onPressed: null,
          statesController: states,
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    expect(states.value, contains(WidgetState.disabled));
  });

  group('activation by intent', () {
    Future<void> focusRegion(WidgetTester tester) async {
      Focus.of(tester.element(find.byType(SizedBox))).requestFocus();
      await tester.pump();
    }

    testWidgets('Space and Enter activate a focused press with no haptic', (
      tester,
    ) async {
      var presses = 0;
      await tester.pumpWidget(
        _widgetsApp(
          _Pressable(
            onPressed: () => presses++,
            haptic: MotionHaptic.lightImpact,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      );
      await focusRegion(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(presses, 2);
      expect(_haptics.played, isEmpty);
    });

    testWidgets('an app remaps the keys with Shortcuts', (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        _widgetsApp(
          Shortcuts(
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.space):
                  DoNothingAndStopPropagationIntent(),
              SingleActivator(LogicalKeyboardKey.keyX): ActivateIntent(),
            },
            child: _Pressable(
              onPressed: () => presses++,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      await focusRegion(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(presses, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      expect(presses, 1);
    });

    testWidgets('an app overrides activation with Actions', (tester) async {
      var presses = 0;
      var overridden = 0;
      await tester.pumpWidget(
        _widgetsApp(
          Actions(
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) => overridden++,
              ),
            },
            child: _Pressable(
              onPressed: () => presses++,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      await focusRegion(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect((presses, overridden), (0, 1));
    });

    testWidgets('a region that does not activate leaves the key unhandled', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _widgetsApp(
          InputRegion(
            interactions: [DragInteraction()],
            focusNode: focus,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.space), isFalse);
    });

    testWidgets('a region that neither activates nor adjusts leaves the keys '
        'to the region below it', (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        _widgetsApp(
          InputRegion(
            interactions: [DragInteraction()],
            child: _Pressable(
              onPressed: () => presses++,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      await focusRegion(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(presses, 2);
    });
  });

  testWidgets('an interaction of its own reports pressed and dragged', (
    tester,
  ) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    final held = _Held();
    await tester.pumpWidget(
      _app(
        Center(
          child: InputRegion(
            interactions: [held],
            statesController: states,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(InputRegion)),
    );
    await tester.pump();
    expect(
      states.value,
      containsAll([WidgetState.pressed, WidgetState.dragged]),
    );
    await gesture.up();
    await tester.pump();
    expect(states.value, isNot(contains(WidgetState.pressed)));
    expect(states.value, isNot(contains(WidgetState.dragged)));
  });

  group('cursor', () {
    MouseCursor? active() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);

    Future<TestGesture> hoverAt(WidgetTester tester, Offset at) async {
      final gesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        pointer: 1,
      );
      await gesture.addPointer(location: at);
      addTearDown(gesture.removePointer);
      await tester.pump();
      return gesture;
    }

    testWidgets('a cursor that resolves on hovered shows on the enter, '
        'before any frame', (tester) async {
      await tester.pumpWidget(
        _app(
          Center(
            child: InputRegion(
              interactions: [PressInteraction()],
              mouseCursor: WidgetStateMouseCursor.resolveWith(
                (states) => states.contains(WidgetState.hovered)
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
              ),
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      final gesture = await hoverAt(tester, Offset.zero);
      expect(active(), SystemMouseCursors.basic);
      await gesture.moveTo(tester.getCenter(find.byType(InputRegion)));
      expect(active(), SystemMouseCursors.click);
    });

    testWidgets('a state change with the mouse away asks for no frame', (
      tester,
    ) async {
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      await tester.pumpWidget(
        _app(
          Center(
            child: InputRegion(
              interactions: [PressInteraction()],
              statesController: states,
              mouseCursor: WidgetStateMouseCursor.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
              ),
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      states.update(WidgetState.selected, true);
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    });

    testWidgets('a state cursor resolves against the region states', (
      tester,
    ) async {
      final cursor = WidgetStateMouseCursor.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? SystemMouseCursors.forbidden
            : states.contains(WidgetState.pressed)
            ? SystemMouseCursors.grabbing
            : states.contains(WidgetState.hovered)
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
      );
      Widget region({required bool enabled}) => _app(
        Center(
          child: InputRegion(
            interactions: [PressInteraction()],
            enabled: enabled,
            mouseCursor: cursor,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      );
      await tester.pumpWidget(region(enabled: true));
      final center = tester.getCenter(find.byType(InputRegion));
      final gesture = await hoverAt(tester, center);
      expect(active(), SystemMouseCursors.click);
      await gesture.down(center);
      await tester.pump();
      expect(active(), SystemMouseCursors.grabbing);
      await gesture.up();
      await tester.pump();
      expect(active(), SystemMouseCursors.click);
      await tester.pumpWidget(region(enabled: false));
      expect(active(), SystemMouseCursors.forbidden);
    });

    testWidgets('the default is adaptive clickable for what activates or '
        'adjusts and defers otherwise', (tester) async {
      Widget region(List<Interaction> interactions) => _app(
        MouseRegion(
          cursor: SystemMouseCursors.text,
          child: Center(
            child: InputRegion(
              interactions: interactions,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      await tester.pumpWidget(region([PressInteraction()]));
      await hoverAt(tester, tester.getCenter(find.byType(InputRegion)));
      expect(
        active(),
        WidgetStateMouseCursor.adaptiveClickable.resolve(const {}),
      );
      await tester.pumpWidget(region([_Value()]));
      await tester.pump();
      expect(
        active(),
        WidgetStateMouseCursor.adaptiveClickable.resolve(const {}),
      );
      await tester.pumpWidget(region([DragInteraction()]));
      await tester.pump();
      expect(active(), SystemMouseCursors.text);
    });
  });

  testWidgets('a hover dwell fires on the motion clock once the mouse '
      'rests, and not after it leaves or the region is disabled', (
    tester,
  ) async {
    final fired = <double>[];
    final dwell = DwellInteraction(duration: 0.3, onDwell: fired.add);
    Widget region({bool enabled = true}) => _app(
      Center(
        child: InputRegion(
          interactions: [PressInteraction(), dwell],
          enabled: enabled,
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    await tester.pumpWidget(region());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(InputRegion)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(fired, isEmpty);
    // The clock dozes on a timer until the due time, then asks for the
    // frame that runs it.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(fired, hasLength(1));
    await mouse.moveTo(Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(InputRegion)));
    await tester.pump(const Duration(milliseconds: 100));
    await mouse.moveTo(Offset.zero);
    await tester.pump(const Duration(seconds: 1));
    expect(fired, hasLength(1));
    await mouse.moveTo(tester.getCenter(find.byType(InputRegion)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(region(enabled: false));
    await tester.pump(const Duration(seconds: 1));
    expect(fired, hasLength(1));
  });

  group('minimum hit size', () {
    Widget small({Size? minimum, VoidCallback? onTap}) => _app(
      Center(
        child: InputRegion(
          interactions: [PressInteraction(onTap: (t) => onTap?.call())],
          semantics: const SemanticsProperties(label: 'small'),
          reach: PressReach(minimumHit: minimum),
          child: const SizedBox(width: 20, height: 20),
        ),
      ),
    );

    testWidgets('taps in the extension press and taps beyond it do not', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        small(minimum: const Size(44, 44), onTap: () => taps++),
      );
      final center = tester.getCenter(find.byType(InputRegion));
      expect(tester.getSize(find.byType(InputRegion)), const Size(20, 20));
      await tester.tapAt(center + const Offset(21, 0));
      await tester.tapAt(center + const Offset(0, -21));
      expect(taps, 2);
      await tester.tapAt(center + const Offset(23, 0));
      await tester.tapAt(center + const Offset(0, 23));
      expect(taps, 2);
    });

    testWidgets('a press holds the finger by the box as it is when the box '
        'moves and shrinks under it', (tester) async {
      var taps = 0;
      final press = [PressInteraction(onTap: (t) => taps++)];
      Widget sized(Size size) => _app(
        Center(
          child: InputRegion(
            interactions: press,
            reach: const PressReach(holdMargin: 10),
            child: SizedBox.fromSize(size: size),
          ),
        ),
      );
      Future<void> pressShrinkRelease(Offset from) async {
        await tester.pumpWidget(sized(const Size(200, 100)));
        final center = tester.getCenter(find.byType(InputRegion));
        final gesture = await tester.startGesture(center);
        await tester.pumpWidget(sized(const Size(40, 20)));
        await gesture.moveTo(center + from);
        await gesture.up();
      }

      await pressShrinkRelease(const Offset(60, 0));
      expect(taps, 0, reason: 'inside the box at the touch, 40 past it now');
      await pressShrinkRelease(const Offset(29, 0));
      expect(taps, 1, reason: '9 past the box as it is now');
    });

    testWidgets('the semantics rectangle grows and meets the iOS tap '
        'target guideline', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(small(minimum: const Size(44, 44)));
      expect(
        tester.getSemantics(find.byType(InputRegion)),
        matchesSemantics(
          label: 'small',
          rect: const Rect.fromLTRB(-12, -12, 32, 32),
          textDirection: TextDirection.ltr,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await tester.pumpWidget(small());
      await expectLater(tester, doesNotMeetGuideline(iOSTapTargetGuideline));
      handle.dispose();
    });
  });

  group('value commands', () {
    Widget value(
      _Value interaction, {
      TextDirection direction = TextDirection.ltr,
      bool enabled = true,
      MotionHaptic? haptic,
      ValueListenable<AdjustRange>? range,
      VerticalDirection grows = VerticalDirection.up,
    }) => MotionHapticScope(
      player: _haptics,
      child: WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => Directionality(
          textDirection: direction,
          child: Center(
            child: InputRegion(
              interactions: [interaction],
              enabled: enabled,
              semantics: const SemanticsProperties(label: 'level'),
              autofocus: true,
              feedback: (_) => haptic,
              adjustRange: range,
              adjustGrows: grows,
              child: const SizedBox(width: 120, height: 30),
            ),
          ),
        ),
      ),
    );

    testWidgets('the default keys step a value, arrows mirrored in '
        'right-to-left', (tester) async {
      final ltr = _Value();
      await tester.pumpWidget(value(ltr));
      await tester.pump();
      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.home,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.pageUp,
        LogicalKeyboardKey.pageDown,
      ]) {
        await tester.sendKeyEvent(key);
      }
      expect(ltr.heard, [
        (ValueCommand.increase, InputSource.keyboard),
        (ValueCommand.decrease, InputSource.keyboard),
        (ValueCommand.increase, InputSource.keyboard),
        (ValueCommand.decrease, InputSource.keyboard),
        (ValueCommand.toMinimum, InputSource.keyboard),
        (ValueCommand.toMaximum, InputSource.keyboard),
        (ValueCommand.increaseLarge, InputSource.keyboard),
        (ValueCommand.decreaseLarge, InputSource.keyboard),
      ]);
      final rtl = _Value();
      await tester.pumpWidget(value(rtl, direction: TextDirection.rtl));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(rtl.heard, [
        (ValueCommand.decrease, InputSource.keyboard),
        (ValueCommand.increase, InputSource.keyboard),
      ]);
      expect(_haptics.played, isEmpty);
    });

    testWidgets('a value that grows down, as a list does, steps forward on '
        'the down arrow and Page Down', (tester) async {
      final down = _Value();
      await tester.pumpWidget(value(down, grows: VerticalDirection.down));
      await tester.pump();
      for (final key in [
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.pageDown,
        LogicalKeyboardKey.pageUp,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.home,
      ]) {
        await tester.sendKeyEvent(key);
      }
      expect(down.heard, [
        (ValueCommand.increase, InputSource.keyboard),
        (ValueCommand.decrease, InputSource.keyboard),
        (ValueCommand.increaseLarge, InputSource.keyboard),
        (ValueCommand.decreaseLarge, InputSource.keyboard),
        (ValueCommand.increase, InputSource.keyboard),
        (ValueCommand.toMinimum, InputSource.keyboard),
      ]);
    });

    testWidgets('an app overrides a command with Actions', (tester) async {
      final heard = _Value();
      final overridden = <ValueCommand>[];
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (context, _) => Actions(
            actions: {
              AdjustValueIntent: CallbackAction<AdjustValueIntent>(
                onInvoke: (intent) => overridden.add(intent.command),
              ),
            },
            child: Center(
              child: InputRegion(
                interactions: [heard],
                autofocus: true,
                child: const SizedBox(width: 120, height: 30),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      expect(heard.heard, isEmpty);
      expect(overridden, [ValueCommand.toMaximum]);
    });

    testWidgets('at an end the region offers neither the action nor the '
        'keys toward it, and follows the range without a rebuild', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final range = ValueNotifier(const AdjustRange(canIncrease: false));
      addTearDown(range.dispose);
      final interaction = _Value();
      await tester.pumpWidget(value(interaction, range: range));
      await tester.pump();
      SemanticsData data() =>
          tester.getSemantics(find.byType(InputRegion)).getSemanticsData();
      expect(data().hasAction(SemanticsAction.increase), isFalse);
      expect(data().hasAction(SemanticsAction.decrease), isTrue);
      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.pageUp,
        LogicalKeyboardKey.arrowLeft,
      ]) {
        await tester.sendKeyEvent(key);
      }
      expect(interaction.heard, [
        (ValueCommand.decrease, InputSource.keyboard),
      ]);
      range.value = const AdjustRange.of(0, min: 0, max: 1);
      await tester.pump();
      expect(data().hasAction(SemanticsAction.increase), isTrue);
      expect(data().hasAction(SemanticsAction.decrease), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(interaction.heard.last, (
        ValueCommand.increase,
        InputSource.keyboard,
      ));
      expect(interaction.heard, hasLength(2));
      semantics.dispose();
    });

    testWidgets('accessibility increases and decreases with exact '
        'semantics', (tester) async {
      final semantics = tester.ensureSemantics();
      final interaction = _Value();
      await tester.pumpWidget(value(interaction, haptic: .lightImpact));
      await tester.pump();
      expect(
        tester.getSemantics(find.byType(InputRegion)),
        matchesSemantics(
          label: 'level',
          textDirection: TextDirection.ltr,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasFocusAction: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      tester.semantics.increase(find.semantics.byLabel('level'));
      tester.semantics.decrease(find.semantics.byLabel('level'));
      expect(interaction.heard, [
        (ValueCommand.increase, InputSource.accessibility),
        (ValueCommand.decrease, InputSource.accessibility),
      ]);
      expect(_haptics.played, isEmpty);
      await tester.pumpWidget(value(_Value(), enabled: false));
      await tester.pump();
      expect(
        tester.getSemantics(find.byType(InputRegion)),
        matchesSemantics(
          label: 'level',
          textDirection: TextDirection.ltr,
          hasEnabledState: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('focus', () {
    String? focused() => FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<InputRegion>()
        ?.semantics
        ?.label;

    testWidgets('Tab skips a region that takes no key unless it was given '
        'a focus node', (tester) async {
      final given = FocusNode();
      addTearDown(given.dispose);
      Widget region(String label, Interaction interaction, [FocusNode? n]) =>
          InputRegion(
            interactions: [interaction],
            semantics: SemanticsProperties(label: label),
            focusNode: n,
            child: const SizedBox(width: 40, height: 40),
          );
      await tester.pumpWidget(
        _widgetsApp(
          FocusScope(
            autofocus: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                region('press', PressInteraction()),
                region('drag', DragInteraction()),
                region('value', _Value()),
                region('given', DragInteraction(), given),
              ],
            ),
          ),
        ),
      );
      final order = <String?>[];
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        order.add(focused());
      }
      expect(order, ['press', 'value', 'given']);
    });

    testWidgets('the focused state shows only in keyboard mode', (
      tester,
    ) async {
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _widgetsApp(
          InputRegion(
            interactions: [PressInteraction()],
            statesController: states,
            focusNode: focus,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      );
      await tester.tap(find.byType(InputRegion));
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      expect(states.value, isNot(contains(WidgetState.focused)));
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      expect(states.value, isNot(contains(WidgetState.focused)));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(states.value, contains(WidgetState.focused));
      await tester.tap(find.byType(InputRegion));
      expect(focus.hasPrimaryFocus, isTrue);
      expect(states.value, isNot(contains(WidgetState.focused)));
    });

    testWidgets('on a desktop a click that focuses lights no ring, a key '
        'does, and a shortcut does not', (tester) async {
      final states = WidgetStatesController();
      final focus = FocusNode();
      addTearDown(states.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _widgetsApp(
          InputRegion(
            interactions: [PressInteraction()],
            statesController: states,
            focusNode: focus,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      );
      expect(
        FocusManager.instance.highlightMode,
        FocusHighlightMode.traditional,
      );
      await tester.tap(find.byType(InputRegion), kind: PointerDeviceKind.mouse);
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      expect(states.value, isNot(contains(WidgetState.focused)));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      expect(states.value, isNot(contains(WidgetState.focused)));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(states.value, contains(WidgetState.focused));
      await tester.tap(find.byType(InputRegion), kind: PointerDeviceKind.mouse);
      expect(focus.hasPrimaryFocus, isTrue);
      expect(states.value, isNot(contains(WidgetState.focused)));
    }, variant: TargetPlatformVariant.desktop());
  });

  group('mouse buttons and wheel', () {
    testWidgets('a secondary click reaches the interaction that asks for it '
        'and never presses', (tester) async {
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      final clicks = <Offset>[];
      var taps = 0;
      await tester.pumpWidget(
        _app(
          Center(
            child: InputRegion(
              interactions: [
                PressInteraction(onTap: (t) => taps++),
                SecondaryClickInteraction(
                  onClick: (t, position) => clicks.add(position),
                ),
              ],
              statesController: states,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      final topLeft = tester.getTopLeft(find.byType(InputRegion));
      final gesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await gesture.down(topLeft + const Offset(10, 5));
      await tester.pump();
      expect(clicks, [const Offset(10, 5)]);
      expect(states.value, isNot(contains(WidgetState.pressed)));
      await gesture.up();
      await tester.pump();
      expect(taps, 0);
      await gesture.removePointer();
    });

    testWidgets("hover comes at its event's stamp, as a touch does", (
      tester,
    ) async {
      final heard = _Times();
      final clock = _StampClock();
      await tester.pumpWidget(
        _app(
          MotionClockScope(
            clock: clock,
            child: Center(
              child: SizedBox(
                width: 80,
                height: 40,
                child: InputRegion(
                  interactions: [heard],
                  child: const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(InputRegion));
      clock.advanceTo(1);
      const stamp = Duration(milliseconds: 1120);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(center, timeStamp: stamp));
      await tester.sendEventToBinding(mouse.down(center, timeStamp: stamp));
      await tester.sendEventToBinding(mouse.up(timeStamp: stamp));
      expect(heard.down, 1.12);
      expect(heard.hover, heard.down);
    });

    testWidgets('a clock scope swapped while the region is idle stamps its '
        'next touch; a touch keeps the clock it started on', (tester) async {
      final heard = Stamps();
      final region = Center(
        child: SizedBox(
          width: 80,
          height: 40,
          child: InputRegion(interactions: [heard], child: const SizedBox()),
        ),
      );
      Widget under(MotionClock clock) =>
          _app(MotionClockScope(clock: clock, child: region));
      await tester.pumpWidget(under(ShiftedClock(0)));
      await tester.pumpWidget(under(ShiftedClock(100)));
      final center = tester.getCenter(find.byType(InputRegion));
      final touch = await tester.startGesture(center);
      await tester.pumpWidget(under(ShiftedClock(200)));
      await touch.up();
      await tester.pump(const Duration(seconds: 1));
      await tester.tapAt(center);
      expect(heard.times, [100, 100, 200, 200]);
    });

    testWidgets('the wheel reaches an interaction that takes it, and scrolls '
        'the list otherwise', (tester) async {
      final wheel = _WheelHeard();
      Widget list(List<Interaction> interactions) => _list(
        InputRegion(interactions: interactions, child: const SizedBox.expand()),
      );
      await tester.pumpWidget(list([wheel]));
      final center = tester.getCenter(find.byType(InputRegion));
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(center));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 30)));
      await tester.pump();
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(wheel.deltas, [const Offset(0, 30)]);
      expect(scroll.position.pixels, 0);
      await tester.pumpWidget(list([PressInteraction()]));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 30)));
      await tester.pump();
      expect(scroll.position.pixels, 30);
    });
  });

  testWidgets('a haptic scope turns the feedback of the regions below off, '
      'and an inner scope cannot turn it back on', (tester) async {
    Widget pressable({required bool outer, required bool inner}) => _app(
      MotionHapticScope(
        enabled: outer,
        child: MotionHapticScope(
          enabled: inner,
          child: Center(
            child: _Pressable(
              onPressed: () {},
              haptic: MotionHaptic.mediumImpact,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      ),
    );
    for (final (outer, inner) in [
      (true, true),
      (false, true),
      (true, false),
    ]) {
      await tester.pumpWidget(pressable(outer: outer, inner: inner));
      await tester.tap(find.byType(_Pressable));
      await tester.pump();
    }
    expect(_haptics.played, [MotionHaptic.mediumImpact]);
  });

  testWidgets("a press's haptic plays for a touch and not for a key or an "
      'assistive tap, while a direct play plays when called, and none below '
      'a scope that turns haptics off', (tester) async {
    final handle = tester.ensureSemantics();
    late BuildContext context;
    var taps = 0;
    Widget region({bool haptics = true}) => _widgetsApp(
      MotionHapticScope(
        enabled: haptics,
        child: Builder(
          builder: (inner) {
            context = inner;
            return InputRegion(
              interactions: [PressInteraction(onTap: (t) => taps++)],
              feedback: (event) =>
                  event is ActivationEvent ? MotionHaptic.heavyImpact : null,
              semantics: const SemanticsProperties(label: 'press'),
              child: const SizedBox(width: 80, height: 40),
            );
          },
        ),
      ),
    );
    await tester.pumpWidget(region());
    await tester.tap(find.byType(InputRegion));
    await tester.pump();
    expect(_haptics.played, [MotionHaptic.heavyImpact]);
    Focus.of(
      tester.element(find.byType(SizedBox).last),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    tester.semantics.tap(find.semantics.byLabel('press'));
    await tester.pump();
    expect(taps, 3);
    expect(_haptics.played, hasLength(1));
    MotionHaptic.selection.play(context);
    expect(_haptics.played, hasLength(2));
    await tester.pumpWidget(region(haptics: false));
    await tester.tap(find.byType(InputRegion));
    MotionHaptic.selection.play(context);
    await tester.pump();
    expect(_haptics.played, hasLength(2));
    handle.dispose();
  });

  test('a region describes its settings for the inspector', () {
    final described = InputRegion(
      interactions: [PressInteraction()],
      enabled: false,
      autofocus: true,
      child: const SizedBox(),
    ).toStringDeep();
    expect(described, contains('interactions:'));
    expect(described, contains('disabled'));
    expect(described, contains('autofocus'));
    expect(described, isNot(contains('reach')));
  });

  testWidgets("a region's selection ticks of one touch are spaced on the "
      'clock the touch holds, though the scope gives another', (tester) async {
    final first = ManualMotionClock();
    final second = ManualMotionClock();
    Widget region(MotionClock clock) => MotionClockScope(
      clock: clock,
      child: _app(
        Center(
          child: InputRegion(
            interactions: [_PingsAtDownAndUp()],
            feedback: (event) => event is _Ping ? MotionHaptic.selection : null,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );
    await tester.pumpWidget(region(first));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(InputRegion)),
    );
    await tester.pumpWidget(region(second));
    await gesture.up();
    expect(_haptics.played, [MotionHaptic.selection]);
  });

  testWidgets("an interaction's own event reaches the region's feedback for "
      'a touch, and plays no haptic for a key even when the event comes '
      'later', (tester) async {
    final heard = <InteractionEvent>[];
    final pings = _LatePing();
    await tester.pumpWidget(
      _widgetsApp(
        InputRegion(
          interactions: [pings],
          feedback: (event) {
            heard.add(event);
            return event is _Ping ? MotionHaptic.heavyImpact : null;
          },
          child: const SizedBox(width: 80, height: 40),
        ),
      ),
    );
    await tester.tap(find.byType(InputRegion));
    await tester.pump();
    expect(heard, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(heard, [isA<_Ping>()]);
    expect(_haptics.played, [MotionHaptic.heavyImpact]);
    Focus.of(
      tester.element(find.byType(SizedBox).last),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(pings.raised.map((ping) => ping.source), [
      InputSource.pointer,
      InputSource.keyboard,
    ]);
    expect(heard, hasLength(1));
    expect(_haptics.played, hasLength(1));
  });

  testWidgets('a long press answers the accessibility long press on the '
      'node around its region, a press recognized and released at once, '
      'with no Semantics of its own and no haptic', (tester) async {
    final handle = tester.ensureSemantics();
    final heard = <String>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: Semantics(
            container: true,
            label: 'card',
            child: InputRegion(
              interactions: [
                LongPressInteraction(
                  onStart: (t) => heard.add('start'),
                  onCommit: (t) => heard.add('commit'),
                ),
              ],
              feedback: (event) => MotionHaptic.heavyImpact,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      ),
    );
    final card = tester.getSemantics(find.byType(InputRegion));
    expect(card.label, 'card');
    expect(
      card.getSemanticsData().hasAction(SemanticsAction.longPress),
      isTrue,
    );
    tester.semantics.longPress(find.semantics.byLabel('card'));
    await tester.pump();
    expect(heard, ['start', 'commit']);
    expect(_haptics.played, isEmpty);
    handle.dispose();
  });

  testWidgets("a command's dismiss answers the accessibility dismiss on the "
      'node around its region', (tester) async {
    final handle = tester.ensureSemantics();
    final heard = <InputSource>[];
    Widget region({required bool enabled}) => _app(
      Center(
        child: Semantics(
          container: true,
          label: 'toast',
          child: InputRegion(
            interactions: [
              CommandInteraction(onDismiss: (input) => heard.add(input.source)),
            ],
            enabled: enabled,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );
    await tester.pumpWidget(region(enabled: true));
    final toast = find.semantics.byLabel('toast');
    tester.semantics.performAction(toast, SemanticsAction.dismiss);
    expect(heard, [InputSource.accessibility]);
    await tester.pumpWidget(region(enabled: false));
    expect(
      tester
          .getSemantics(find.byType(InputRegion))
          .getSemanticsData()
          .hasAction(SemanticsAction.dismiss),
      isFalse,
    );
    handle.dispose();
  });

  group('a build', () {
    Widget region(List<Interaction> interactions, {required bool enabled}) =>
        _app(
          Center(
            child: InputRegion(
              interactions: interactions,
              enabled: enabled,
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        );

    testWidgets('that disables the region ends its touch as disabled', (
      tester,
    ) async {
      final held = _Cancels();
      await tester.pumpWidget(region([held], enabled: true));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InputRegion)),
      );
      await tester.pumpWidget(region([held], enabled: false));
      expect(held.heard, [PointerCancelReason.disabled]);
      await gesture.up();
    });

    testWidgets('that changes the interactions and disables the region ends '
        'the touch as the platform did, once', (tester) async {
      final first = _Cancels();
      final second = _Holds();
      await tester.pumpWidget(region([first], enabled: true));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InputRegion)),
      );
      await tester.pumpWidget(region([second], enabled: false));
      expect(first.heard, [PointerCancelReason.platform]);
      expect(second.heard, isEmpty);
      await gesture.up();
    });

    testWidgets('that rebuilds the interactions keeps the touch with the ones '
        'it started on, and the new ones take the next', (tester) async {
      final taps = <int>[];
      var generation = 0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        _app(
          Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                final built = generation;
                return InputRegion(
                  interactions: [
                    PressInteraction(onTap: (t) => taps.add(built)),
                  ],
                  child: const SizedBox(width: 80, height: 40),
                );
              },
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InputRegion)),
      );
      rebuild(() => generation = 1);
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(taps, [0]);
      await tester.tap(find.byType(InputRegion));
      await tester.pump();
      expect(taps, [0, 1]);
    });

    testWidgets('that rebuilds the interactions and disables the region ends '
        'the touch as disabled, and the rebuilt ones hear the next', (
      tester,
    ) async {
      final first = _Cancels();
      final second = _Cancels();
      await tester.pumpWidget(region([first], enabled: true));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InputRegion)),
      );
      await tester.pumpWidget(region([second], enabled: false));
      expect(first.heard, [PointerCancelReason.disabled]);
      expect(second.heard, isEmpty);
      await gesture.up();
      await tester.pumpWidget(region([second], enabled: true));
      final next = await tester.startGesture(
        tester.getCenter(find.byType(InputRegion)),
      );
      await tester.pumpWidget(region([second], enabled: false));
      expect(second.heard, [PointerCancelReason.disabled]);
      expect(first.heard, hasLength(1));
      await next.up();
    });
  });
}

/// Claims a touch and keeps why each one it held ended early.
base class _Cancels() extends Interaction {
  final List<PointerCancelReason> heard = [];

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        return const InteractionUpdate(verdict: .claimed);
      case PointerCancelInput(:final reason):
        heard.add(reason);
      default:
    }
    return InteractionUpdate.none;
  }
}

/// A [_Cancels] of another kind.
final class _Holds() extends _Cancels {}

/// Answers an activation, a touch's or a key's, with a [_Ping] a tenth of a
/// second later.
final class _LatePing() extends Interaction {
  final List<_Ping> raised = [];

  ({double at, InputSource source})? _pending;

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.activation};

  @override
  double? get nextDue => _pending?.at;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        return const InteractionUpdate(verdict: .claimed);
      case PointerUpInput() || ActivateInput():
        _pending = (at: input.time + 0.1, source: input.source);
      default:
    }
    return InteractionUpdate.none;
  }

  @override
  InteractionUpdate advance(double time) {
    final pending = _pending;
    if (pending == null || time < pending.at) return InteractionUpdate.none;
    _pending = null;
    final ping = _Ping(time: time, source: pending.source);
    raised.add(ping);
    return InteractionUpdate(events: [ping]);
  }
}

/// Raises a [_Ping] at a touch's down and at its up.
final class _PingsAtDownAndUp() extends Interaction {
  @override
  InteractionUpdate handle(InteractionInput input) => switch (input) {
    PointerDownInput() => InteractionUpdate(
      verdict: .claimed,
      events: [_Ping(time: input.time, source: input.source)],
    ),
    PointerUpInput() => InteractionUpdate(
      events: [_Ping(time: input.time, source: input.source)],
    ),
    _ => InteractionUpdate.none,
  };
}

/// What a [_LatePing] raises.
final class const _Ping({required super.time, required super.source})
    extends InteractionEvent {}

final class _StampClock() extends ManualMotionClock {
  @override
  double stamp(Duration timeStamp) =>
      timeStamp.inMicroseconds / Duration.microsecondsPerSecond;
}

final class _Times() extends Interaction {
  double? hover;
  double? down;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerHoverInput(:final time):
        hover ??= time;
      case PointerDownInput(:final time):
        down ??= time;
      default:
    }
    return InteractionUpdate.none;
  }
}

final class _WheelHeard() extends Interaction {
  final List<Offset> deltas = [];

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.wheel};

  @override
  InteractionUpdate handle(InteractionInput input) {
    if (input is PointerScrollInput) deltas.add(input.scrollDelta);
    return InteractionUpdate.none;
  }
}

final class _Value() extends Interaction {
  final List<(ValueCommand, InputSource)> heard = [];

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};

  @override
  InteractionUpdate handle(InteractionInput input) {
    if (input is AdjustInput) heard.add((input.command, input.source));
    return InteractionUpdate.none;
  }
}

final class _Held() extends Interaction {
  this : super(role: InteractionRole.control);

  int? _pointer;

  @override
  bool get pressed => _pointer != null;

  @override
  bool get dragged => _pointer != null;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        _pointer = input.pointer;
        return const InteractionUpdate(verdict: .claimed);
      case PointerUpInput() || PointerCancelInput():
        _pointer = null;
        return const InteractionUpdate(verdict: .recognized);
      default:
        return InteractionUpdate.none;
    }
  }
}

class const _Pressable({
  required final VoidCallback? onPressed,
  required final Widget child,
  final VoidCallback? onLongPress,
  final MotionHaptic? haptic,
  final WidgetStatesController? statesController,
}) extends StatefulWidget {
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState() extends State<_Pressable> {
  late final List<Interaction> _interactions = [
    if (widget.onLongPress != null)
      LongPressInteraction(onStart: (t) => widget.onLongPress?.call()),
    PressInteraction(onTap: (t) => widget.onPressed?.call()),
  ];

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    enabled: widget.onPressed != null,
    statesController: widget.statesController,
    feedback: (event) => event is ActivationEvent ? widget.haptic : null,
    child: widget.child,
  );
}
