import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/raw/control_group.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pickers.dart';

/// One compound picker under test: how it is built with the controllers,
/// the text of a row of its first wheel and of its second.
typedef _Picker = ({
  String name,
  Widget Function({
    FocusNode? focusNode,
    bool autofocus,
    WidgetStatesController? statesController,
    bool enabled,
  })
  build,
  String first,
  String second,
});

final _pickers = <_Picker>[
  (
    name: 'GlassTimePicker',
    build:
        ({
          focusNode,
          autofocus = false,
          statesController,
          enabled = true,
        }) => GlassTimePicker(
          value: DateTime(2026, 10, 3, 9, 41),
          use24HourFormat: true,
          focusNode: focusNode,
          autofocus: autofocus,
          statesController: statesController,
          onChanged: enabled ? (_) {} : null,
        ),
    first: '09',
    second: '41',
  ),
  (
    name: 'GlassCountDownPicker',
    build:
        ({
          focusNode,
          autofocus = false,
          statesController,
          enabled = true,
        }) => GlassCountDownPicker(
          value: const Duration(hours: 2, minutes: 15),
          focusNode: focusNode,
          autofocus: autofocus,
          statesController: statesController,
          onChanged: enabled ? (_) {} : null,
        ),
    first: '2',
    second: '15',
  ),
  (
    name: 'GlassMonthYearPicker',
    build:
        ({
          focusNode,
          autofocus = false,
          statesController,
          enabled = true,
        }) => GlassMonthYearPicker(
          value: DateTime(2026, 10),
          focusNode: focusNode,
          autofocus: autofocus,
          statesController: statesController,
          onChanged: enabled ? (_) {} : null,
        ),
    first: 'October',
    second: '2026',
  ),
];

/// The wheel, counted from the first, that holds the primary focus.
int? _focusedWheel(WidgetTester tester) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return null;
  final wheels = tester.elementList(find.byType(RawGlassWheel)).toList();
  int? found;
  focused.visitAncestorElements((element) {
    final i = wheels.indexOf(element);
    if (i < 0) return true;
    found = i;
    return false;
  });
  return found;
}

void main() {
  useKeyboardFocusHighlight();

  for (final picker in _pickers) {
    group(picker.name, () {
      testWidgets("its focus node is the group's: focusing it focuses the "
          'first wheel, and it has focus while Tab walks the wheels', (
        tester,
      ) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        final states = WidgetStatesController();
        addTearDown(states.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(focusNode: focus, statesController: states)),
        );
        expect(states.value, isEmpty);
        focus.requestFocus();
        await tester.pump();
        expect(_focusedWheel(tester), 0);
        expect(focus.hasFocus, isTrue);
        expect(states.value, {WidgetState.focused});
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusedWheel(tester), 1);
        expect(focus.hasFocus, isTrue);
        expect(states.value, {WidgetState.focused});
        focus.unfocus();
        await tester.pump();
        expect(_focusedWheel(tester), isNull);
        expect(states.value, isEmpty);
      });

      testWidgets("its wheels are one control group, the calendar's "
          'mechanism', (tester) async {
        await tester.pumpWidget(pickerApp(picker.build()));
        expect(find.byType(ControlGroup), findsOneWidget);
      });

      testWidgets('autofocus focuses the first wheel', (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(focusNode: focus, autofocus: true)),
        );
        await tester.pump();
        expect(_focusedWheel(tester), 0);
        expect(focus.hasFocus, isTrue);
      });

      testWidgets('its states show disabled without onChanged and keep what '
          'the app writes', (tester) async {
        final states = WidgetStatesController({WidgetState.selected});
        addTearDown(states.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(statesController: states, enabled: false)),
        );
        await tester.pump();
        expect(states.value, {WidgetState.selected, WidgetState.disabled});
        await tester.pumpWidget(
          pickerApp(picker.build(statesController: states)),
        );
        await tester.pump();
        expect(states.value, {WidgetState.selected});
      });

      testWidgets('its states show hovered over any wheel', (tester) async {
        final states = WidgetStatesController();
        addTearDown(states.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(statesController: states)),
        );
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(find.text(picker.second).last));
        await tester.pump();
        expect(states.value, contains(WidgetState.hovered));
        await mouse.moveTo(Offset.zero);
        await tester.pump();
        expect(states.value, isNot(contains(WidgetState.hovered)));
      });

      testWidgets('its states show dragged while a finger drags a wheel, not '
          'through the glide after it', (tester) async {
        final states = WidgetStatesController();
        addTearDown(states.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(statesController: states)),
        );
        final gesture = await tester.startGesture(
          tester.getCenter(find.text(picker.second).last),
        );
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 20));
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 20));
        expect(states.value, contains(WidgetState.dragged));
        await gesture.up();
        await tester.pump();
        expect(states.value, isNot(contains(WidgetState.dragged)));
        await settlePicker(tester);
        expect(states.value, isEmpty);
      });

      testWidgets('a mouse dragging a wheel does not turn it, so its states '
          'do not show dragged', (tester) async {
        final states = WidgetStatesController();
        addTearDown(states.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(statesController: states)),
        );
        final mouse = await tester.startGesture(
          tester.getCenter(find.text(picker.second).last),
          kind: PointerDeviceKind.mouse,
        );
        for (var i = 0; i < 3; i++) {
          await mouse.moveBy(const Offset(0, -20));
          await tester.pump(const Duration(milliseconds: 20));
          expect(states.value, isNot(contains(WidgetState.dragged)));
        }
        await mouse.up();
        await tester.pump();
      });

      testWidgets('a finger on a disabled picker does not show dragged', (
        tester,
      ) async {
        final states = WidgetStatesController();
        addTearDown(states.dispose);
        await tester.pumpWidget(
          pickerApp(picker.build(statesController: states, enabled: false)),
        );
        final gesture = await tester.startGesture(
          tester.getCenter(find.text(picker.second).last),
        );
        for (var i = 0; i < 3; i++) {
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump(const Duration(milliseconds: 20));
          expect(states.value, {WidgetState.disabled});
        }
        await gesture.up();
        await tester.pump();
      });
    });
  }

  testWidgets("a time picker's states follow it from 24 to 12 hours", (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    Widget time({required bool use24}) => GlassTimePicker(
      value: DateTime(2026, 10, 3, 9, 41),
      use24HourFormat: use24,
      focusNode: focus,
      statesController: states,
      onChanged: (_) {},
    );
    await tester.pumpWidget(pickerApp(time(use24: true)));
    await tester.pumpWidget(pickerApp(time(use24: false)));
    focus.requestFocus();
    await tester.pump();
    expect(states.value, {WidgetState.focused});
    for (var i = 1; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focusedWheel(tester), i);
      expect(focus.hasFocus, isTrue);
      expect(states.value, {WidgetState.focused});
    }
  });
}
