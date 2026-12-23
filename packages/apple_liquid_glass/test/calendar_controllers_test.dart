import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/raw/control_group.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pickers.dart';

Widget _calendar({
  DateTime? value,
  FocusNode? focusNode,
  bool autofocus = false,
  WidgetStatesController? statesController,
  bool enabled = true,
  bool defersDays = false,
}) => GlassDatePicker(
  value: value ?? DateTime(2026, 10, 15, 9, 41),
  today: DateTime(2026, 10, 3),
  firstDayOfWeek: DateTime.sunday,
  focusNode: focusNode,
  autofocus: autofocus,
  statesController: statesController,
  defersDays: defersDays,
  onChanged: enabled ? (_) {} : null,
);

/// The label of the semantics node that has the input focus.
String? _focused(WidgetTester tester) {
  String? found;
  bool visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isFocused == Tristate.isTrue) {
      found = data.label;
      return false;
    }
    node.visitChildren(visit);
    return found == null;
  }

  final root = tester.binding.renderViews.first.owner!.semanticsOwner!;
  visit(root.rootSemanticsNode!);
  return found;
}

/// Runs [body] with the semantics on, which [_focused] reads.
WidgetTesterCallback _withSemantics(WidgetTesterCallback body) =>
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await body(tester);
      } finally {
        semantics.dispose();
      }
    };

/// The node of the calendar's group, the one it makes without an app's.
FocusNode _groupNode(WidgetTester tester) => tester
    .widget<Focus>(
      find
          .descendant(
            of: find.byType(ControlGroup),
            matching: find.byType(Focus),
          )
          .first,
    )
    .focusNode!;

void main() {
  useKeyboardFocusHighlight();

  testWidgets(
    "its focus node is the group's: focusing it focuses the picked "
    'day, and it has focus while Tab walks the title, the arrows and the '
    'days, in their order',
    _withSemantics((tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      await tester.pumpWidget(
        pickerApp(_calendar(focusNode: focus, statesController: states)),
      );
      expect(states.value, isEmpty);
      focus.requestFocus();
      await tester.pump();
      expect(_focused(tester), contains('October 15, 2026'));
      expect(focus.hasFocus, isTrue);
      expect(states.value, {WidgetState.focused});
      for (final part in [
        'Show year picker',
        'Previous month',
        'Next month',
        'October 15, 2026',
      ]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focused(tester), contains(part));
        expect(focus.hasFocus, isTrue, reason: part);
        expect(states.value, {WidgetState.focused}, reason: part);
      }
      focus.unfocus();
      await tester.pump();
      expect(focus.hasFocus, isFalse);
      expect(states.value, isEmpty);
    }),
  );

  testWidgets(
    'an arrow key that turns the month keeps the focus and the '
    'focused state through the turn',
    _withSemantics((tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      await tester.pumpWidget(
        pickerApp(
          _calendar(
            value: DateTime(2026, 10, 31, 9, 41),
            focusNode: focus,
            statesController: states,
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      expect(_focused(tester), contains('October 31, 2026'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        expect(states.value, {WidgetState.focused}, reason: 'frame $i');
      }
      await settlePicker(tester);
      expect(_focused(tester), contains('November 7, 2026'));
      expect(focus.hasFocus, isTrue);
      expect(states.value, {WidgetState.focused});
      focus.unfocus();
      await tester.pump();
      expect(states.value, isEmpty);
    }),
  );

  testWidgets(
    'while the month and year wheels show, focusing it focuses '
    'the title, and it has focus while a wheel does',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(pickerApp(_calendar(focusNode: focus)));
      await tester.tap(find.text('October 2026'));
      await settlePicker(tester);
      final title = tester
          .widget<InputRegion>(
            find
                .ancestor(
                  of: find.text('October 2026'),
                  matching: find.byType(InputRegion),
                )
                .first,
          )
          .focusNode;
      focus.requestFocus();
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, same(title));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final primary = FocusManager.instance.primaryFocus!.context!;
      expect(
        primary.findAncestorWidgetOfExactType<RawGlassWheel>(),
        isNotNull,
      );
      expect(focus.hasFocus, isTrue);
    },
  );

  group('autofocus', () {
    testWidgets(
      'focuses the picked day when the calendar is first built',
      _withSemantics((tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        await tester.pumpWidget(
          pickerApp(_calendar(focusNode: focus, autofocus: true)),
        );
        await tester.pump();
        expect(_focused(tester), contains('October 15, 2026'));
        expect(focus.hasFocus, isTrue);
      }),
    );

    testWidgets(
      'focuses the picked day once deferred days appear',
      _withSemantics((tester) async {
        await tester.pumpWidget(
          pickerApp(_calendar(autofocus: true, defersDays: true)),
        );
        expect(find.text('15'), findsNothing);
        await tester.pump();
        await tester.pump();
        expect(find.text('15'), findsOneWidget);
        expect(_focused(tester), contains('October 15, 2026'));
      }),
    );

    testWidgets(
      'does not focus a disabled calendar, nor the days of a later '
      'month',
      _withSemantics((tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        await tester.pumpWidget(
          pickerApp(
            _calendar(focusNode: focus, autofocus: true, enabled: false),
          ),
        );
        await tester.pump();
        expect(focus.hasFocus, isFalse);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          pickerApp(_calendar(focusNode: focus, autofocus: true)),
        );
        await tester.pump();
        expect(focus.hasFocus, isTrue);
        focus.unfocus();
        await tester.pump();
        await tester.pumpWidget(
          pickerApp(
            _calendar(
              value: DateTime(2026, 11, 15, 9, 41),
              focusNode: focus,
              autofocus: true,
            ),
          ),
        );
        await settlePicker(tester);
        expect(find.text('November 2026'), findsOneWidget);
        expect(focus.hasFocus, isFalse);
        expect(_focused(tester), isNull);
      }),
    );
  });

  group('its focus node', () {
    testWidgets(
      "an app's node swapped for another keeps forwarding, and "
      'neither is disposed',
      _withSemantics((tester) async {
        final first = FocusNode();
        addTearDown(first.dispose);
        final second = FocusNode();
        addTearDown(second.dispose);
        await tester.pumpWidget(pickerApp(_calendar(focusNode: first)));
        await tester.pumpWidget(pickerApp(_calendar(focusNode: second)));
        second.requestFocus();
        await tester.pump();
        expect(_focused(tester), contains('October 15, 2026'));
        expect(second.hasFocus, isTrue);
        expect(first.hasFocus, isFalse);
        await tester.pumpWidget(const SizedBox());
        expect(ChangeNotifier.debugAssertNotDisposed(first), isTrue);
        expect(ChangeNotifier.debugAssertNotDisposed(second), isTrue);
      }),
    );

    testWidgets(
      "the calendar's own nodes are disposed: the group's when an "
      "app's takes its place, the days' when it leaves",
      _withSemantics((tester) async {
        await tester.pumpWidget(pickerApp(_calendar()));
        final own = _groupNode(tester);
        final days = tester
            .widget<InputZones<DateTime>>(find.byType(InputZones<DateTime>))
            .focusNode!;
        final app = FocusNode();
        addTearDown(app.dispose);
        await tester.pumpWidget(pickerApp(_calendar(focusNode: app)));
        expect(
          () => ChangeNotifier.debugAssertNotDisposed(own),
          throwsFlutterError,
        );
        expect(_groupNode(tester), same(app));
        app.requestFocus();
        await tester.pump();
        expect(_focused(tester), contains('October 15, 2026'));
        await tester.pumpWidget(const SizedBox());
        expect(
          () => ChangeNotifier.debugAssertNotDisposed(days),
          throwsFlutterError,
        );
        expect(ChangeNotifier.debugAssertNotDisposed(app), isTrue);
      }),
    );
  });

  group('its states', () {
    testWidgets('show disabled without onChanged and keep what the app '
        'writes', (tester) async {
      final states = WidgetStatesController({WidgetState.selected});
      addTearDown(states.dispose);
      await tester.pumpWidget(
        pickerApp(_calendar(statesController: states, enabled: false)),
      );
      expect(states.value, {WidgetState.selected, WidgetState.disabled});
      await tester.pumpWidget(pickerApp(_calendar(statesController: states)));
      expect(states.value, {WidgetState.selected});
    });

    testWidgets('show hovered over the title, an arrow and a day, not over '
        'an empty cell', (tester) async {
      final states = WidgetStatesController({WidgetState.error});
      addTearDown(states.dispose);
      await tester.pumpWidget(pickerApp(_calendar(statesController: states)));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      final arrows = find.byType(GlassDatePickerArrowChevron);
      final sunday = tester.getCenter(find.text('4'));
      for (final (name, at) in [
        ('title', tester.getCenter(find.text('October 2026'))),
        ('previous', tester.getCenter(arrows.first)),
        ('next', tester.getCenter(arrows.last)),
        ('day', tester.getCenter(find.text('15'))),
        ('empty cell', Offset(sunday.dx, sunday.dy - 45)),
        ('outside', Offset.zero),
      ]) {
        await mouse.moveTo(at);
        await tester.pump();
        expect(states.value, {
          WidgetState.error,
          if (name != 'empty cell' && name != 'outside') WidgetState.hovered,
        }, reason: name);
      }
    });

    testWidgets('show dragged while a finger drags the month pages, and no '
        'press of the day under it', (tester) async {
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      await tester.pumpWidget(pickerApp(_calendar(statesController: states)));
      final finger = await tester.startGesture(
        tester.getCenter(find.text('15')),
      );
      await tester.pump(const Duration(milliseconds: 20));
      expect(states.value, isEmpty);
      for (var i = 0; i < 2; i++) {
        await finger.moveBy(const Offset(-20, 0));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(states.value, {WidgetState.dragged});
      await finger.up();
      await tester.pump();
      expect(states.value, isEmpty);
      await settlePicker(tester);
      expect(states.value, isEmpty);
    });

    testWidgets('move to a controller that takes the place of another', (
      tester,
    ) async {
      final first = WidgetStatesController({WidgetState.selected});
      addTearDown(first.dispose);
      final second = WidgetStatesController({WidgetState.error});
      addTearDown(second.dispose);
      await tester.pumpWidget(
        pickerApp(_calendar(statesController: first, enabled: false)),
      );
      expect(first.value, {WidgetState.selected, WidgetState.disabled});
      await tester.pumpWidget(
        pickerApp(_calendar(statesController: second, enabled: false)),
      );
      expect(first.value, {WidgetState.selected, WidgetState.disabled});
      expect(second.value, {WidgetState.error, WidgetState.disabled});
    });
  });
}
