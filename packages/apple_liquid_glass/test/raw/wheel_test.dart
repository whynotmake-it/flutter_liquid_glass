import 'dart:async';

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const double _row = 40;

Widget _app(Widget child, {MotionHapticPlayer? haptics}) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => Center(
    child: SizedBox(
      width: 100,
      height: 200,
      child: haptics == null
          ? child
          : MotionHapticScope(player: haptics, child: child),
    ),
  ),
);

/// A wheel of [count] rows whose app takes each value it reports, or keeps
/// [start] when [follows] is false; [reports] hears its rests and [rows]
/// each row it comes to, with its laps.
class const _Host({
  required final List<int> reports,
  final List<(int, int)>? rows,
  final int start = 0,
  final int count = 10,
  final bool looping = false,
  final bool follows = true,
  final FocusNode? focusNode,
  final FixedExtentScrollController? scrollController,
  final ValueNotifier<int>? rebuilds,
  final WidgetStatesController? statesController,
}) extends StatefulWidget {
  @override
  State<_Host> createState() => _HostState();
}

class _HostState() extends State<_Host> {
  late int _value = widget.start;

  @override
  void initState() {
    super.initState();
    widget.rebuilds?.addListener(_rebuild);
  }

  @override
  void dispose() {
    widget.rebuilds?.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) => RawGlassWheel(
    count: widget.count,
    value: _value,
    looping: widget.looping,
    cylinder: const GlassPickerCylinder(height: 200, row: _row),
    focusNode: widget.focusNode,
    scrollController: widget.scrollController,
    statesController: widget.statesController,
    semanticLabel: 'Hour',
    rowLabel: (row) => '$row',
    onChanged: (row) {
      widget.reports.add(row);
      if (widget.follows) setState(() => _value = row);
    },
    onRowChanged: widget.rows == null
        ? null
        : (row, laps) => widget.rows!.add((row, laps)),
    rowBuilder: (context, row) => Text('$row'),
  );
}

FixedExtentScrollController _controller(WidgetTester tester) =>
    tester
            .widget<ListWheelScrollView>(find.byType(ListWheelScrollView))
            .controller!
        as FixedExtentScrollController;

int _shownRow(WidgetTester tester) => _controller(tester).selectedItem;

Future<void> _drag(WidgetTester tester, int rows) async {
  await tester.timedDragFrom(
    tester.getCenter(find.byType(RawGlassWheel)),
    Offset(0, -rows * _row),
    const Duration(seconds: 1),
  );
  await tester.pumpAndSettle();
}

Future<FocusNode> _focused(WidgetTester tester) async {
  final focus = FocusNode();
  addTearDown(focus.dispose);
  return focus;
}

void main() {
  testWidgets('a row the parent sets while a finger turns the wheel shows '
      'once the wheel stops', (tester) async {
    Widget wheel(int value) => _app(
      RawGlassWheel(
        count: 10,
        value: value,
        looping: false,
        cylinder: const GlassPickerCylinder(height: 200, row: _row),
        semanticLabel: 'Hour',
        rowLabel: (row) => '$row',
        onChanged: (_) {},
        rowBuilder: (context, row) => Text('$row'),
      ),
    );
    await tester.pumpWidget(wheel(0));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassWheel)),
    );
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump();
    await tester.pumpWidget(wheel(7));
    await tester.pump();
    expect(_shownRow(tester), isNot(7));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_shownRow(tester), 7);
  });

  testWidgets('a value the app sets animates without reporting the rows it '
      'passes or clicking for them', (tester) async {
    final haptics = MotionHapticRecorder();
    final reports = <int>[];
    Widget wheel(int value) => _app(
      RawGlassWheel(
        count: 10,
        value: value,
        looping: false,
        animatesValue: true,
        cylinder: const GlassPickerCylinder(height: 200, row: _row),
        onChanged: reports.add,
        rowBuilder: (context, row) => Text('$row'),
      ),
      haptics: haptics,
    );
    await tester.pumpWidget(wheel(0));
    await tester.pumpWidget(wheel(6));
    await tester.pumpAndSettle();
    expect(_shownRow(tester), 6);
    expect(reports, isEmpty);
    expect(haptics.played, isEmpty);
    await tester.pumpWidget(wheel(5));
    await tester.pumpAndSettle();
    await _drag(tester, 1);
    expect(reports, [6]);
    expect(haptics.played, [MotionHaptic.selection]);
  });

  testWidgets('a drag hears each row it crosses with a haptic and reports '
      'the row it rests on once', (tester) async {
    final haptics = MotionHapticRecorder();
    final reports = <int>[];
    final rows = <(int, int)>[];
    await tester.pumpWidget(
      _app(
        _Host(reports: reports, rows: rows),
        haptics: haptics,
      ),
    );
    await _drag(tester, 3);
    expect(rows, [(1, 0), (2, 0), (3, 0)]);
    expect(haptics.played, List.filled(3, MotionHaptic.selection));
    expect(reports, [3]);
    expect(_shownRow(tester), 3);
  });

  testWidgets('a fling caught, dragged on and let go reports once, at '
      'rest', (tester) async {
    final reports = <int>[];
    final rows = <(int, int)>[];
    await tester.pumpWidget(
      _app(_Host(reports: reports, rows: rows, count: 60)),
    );
    final center = tester.getCenter(find.byType(RawGlassWheel));
    await tester.flingFrom(center, const Offset(0, -80), 1500);
    await tester.pumpMotionFrames(6);
    expect(rows, isNotEmpty);
    expect(reports, isEmpty);
    final caught = await tester.startGesture(center);
    await tester.pump(glassPumpStep);
    await caught.moveBy(const Offset(0, -20));
    await tester.pump(glassPumpStep);
    await caught.moveBy(const Offset(0, -60));
    await tester.pump(glassPumpStep);
    expect(reports, isEmpty);
    await caught.up();
    await tester.pumpAndSettle();
    expect(reports, [_shownRow(tester)]);
  });

  testWidgets('a fling caught and held reports nothing until the finger '
      'lifts', (tester) async {
    final reports = <int>[];
    await tester.pumpWidget(_app(_Host(reports: reports, count: 60)));
    final center = tester.getCenter(find.byType(RawGlassWheel));
    await tester.flingFrom(center, const Offset(0, -80), 1500);
    await tester.pumpMotionFrames(6);
    final held = await tester.startGesture(center);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(reports, isEmpty);
    await held.up();
    await tester.pumpAndSettle();
    expect(reports, hasLength(1));
    expect(reports.single, _shownRow(tester));
  });

  testWidgets("five notches of a mouse wheel, each before the last one's "
      'snap ends, report once', (
    tester,
  ) async {
    final reports = <int>[];
    final rows = <(int, int)>[];
    await tester.pumpWidget(
      _app(_Host(reports: reports, rows: rows, count: 60)),
    );
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    tester.binding.handlePointerEvent(
      mouse.hover(tester.getCenter(find.byType(RawGlassWheel))),
    );
    for (var i = 0; i < 5; i++) {
      tester.binding.handlePointerEvent(mouse.scroll(const Offset(0, 25)));
      await tester.pump(const Duration(milliseconds: 30));
      expect(reports, isEmpty);
    }
    await tester.pumpAndSettle();
    expect(rows.length, greaterThan(1));
    expect(reports, [_shownRow(tester)]);
  });

  testWidgets('keys step the value, each step reported once at rest', (
    tester,
  ) async {
    final reports = <int>[];
    final focus = await _focused(tester);
    await tester.pumpWidget(
      _app(_Host(reports: reports, start: 5, focusNode: focus)),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(reports, [6]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(reports, [6, 5]);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    expect(reports.last, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(reports.last, 9);
    expect(_shownRow(tester), 9);
  });

  testWidgets("a key's step takes 0.3 s and reports at its end", (
    tester,
  ) async {
    final reports = <int>[];
    final focus = await _focused(tester);
    await tester.pumpWidget(
      _app(_Host(reports: reports, start: 5, focusNode: focus)),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    expect(reports, isEmpty);
    expect(_controller(tester).offset, lessThan(6 * _row));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump();
    expect(_controller(tester).offset, 6 * _row);
    expect(reports, [6]);
  });

  testWidgets('Page Up over several rows reports once', (tester) async {
    final reports = <int>[];
    final rows = <(int, int)>[];
    final focus = await _focused(tester);
    await tester.pumpWidget(
      _app(_Host(reports: reports, rows: rows, count: 20, focusNode: focus)),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    expect(rows.length, greaterThan(1));
    expect(rows.last, (5, 0));
    expect(reports, [5]);
  });

  testWidgets('a held arrow key steps on and reports once', (tester) async {
    final reports = <int>[];
    final focus = await _focused(tester);
    await tester.pumpWidget(
      _app(_Host(reports: reports, count: 60, focusNode: focus)),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowUp);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowUp);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(reports, [6]);
    expect(_shownRow(tester), 6);
  });

  testWidgets('a parent that rebuilds with the old value during a key step '
      'does not pull the wheel back', (tester) async {
    final reports = <int>[];
    final rebuilds = ValueNotifier(0);
    addTearDown(rebuilds.dispose);
    final focus = await _focused(tester);
    await tester.pumpWidget(
      _app(
        _Host(
          reports: reports,
          start: 5,
          follows: false,
          focusNode: focus,
          rebuilds: rebuilds,
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    rebuilds.value++;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_controller(tester).offset, greaterThan(5 * _row));
    await tester.pumpAndSettle();
    expect(reports, [6]);
    expect(_shownRow(tester), 5);
  });

  testWidgets('screen readers increase and decrease the value', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final reports = <int>[];
    await tester.pumpWidget(_app(_Host(reports: reports, start: 3)));
    final wheel = find.bySemanticsLabel('Hour');
    final data = tester.getSemantics(wheel).getSemanticsData();
    expect(data.value, '3');
    expect(data.increasedValue, '4');
    expect(data.decreasedValue, '2');
    tester.semantics.increase(find.semantics.byLabel('Hour'));
    await tester.pumpAndSettle();
    expect(reports, [4]);
    tester.semantics.decrease(find.semantics.byLabel('Hour'));
    await tester.pumpAndSettle();
    expect(reports, [4, 3]);
    expect(tester.getSemantics(wheel).value, '3');
    handle.dispose();
  });

  testWidgets('a wheel whose app keeps its value reports once and turns '
      'back to it', (tester) async {
    final reports = <int>[];
    await tester.pumpWidget(_app(_Host(reports: reports, follows: false)));
    await _drag(tester, 2);
    expect(reports, [2]);
    expect(_shownRow(tester), 0);
  });

  testWidgets('a turn that comes back to its row reports nothing', (
    tester,
  ) async {
    final reports = <int>[];
    final rows = <(int, int)>[];
    await tester.pumpWidget(
      _app(_Host(reports: reports, rows: rows, start: 4)),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(RawGlassWheel)),
    );
    for (final dy in [-20.0, -40.0, -20.0, 20.0, 40.0, 20.0]) {
      await gesture.moveBy(Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(rows, isNotEmpty);
    expect(_shownRow(tester), 4);
    expect(reports, isEmpty);
  });

  testWidgets("an app's moves on the controller it passes are silent, and a "
      'rebuild returns the wheel to its value', (tester) async {
    final haptics = MotionHapticRecorder();
    final reports = <int>[];
    final rows = <(int, int)>[];
    final rebuilds = ValueNotifier(0);
    addTearDown(rebuilds.dispose);
    final controller = FixedExtentScrollController(initialItem: 7);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        _Host(
          reports: reports,
          rows: rows,
          start: 2,
          scrollController: controller,
          rebuilds: rebuilds,
        ),
        haptics: haptics,
      ),
    );
    await tester.pump();
    expect(controller.selectedItem, 2);
    controller.jumpToItem(8);
    await tester.pump();
    expect(controller.selectedItem, 8);
    unawaited(
      controller.animateToItem(
        4,
        duration: const Duration(milliseconds: 200),
        curve: Curves.linear,
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 4);
    expect(reports, isEmpty);
    expect(rows, isEmpty);
    expect(haptics.played, isEmpty);
    rebuilds.value++;
    await tester.pumpAndSettle();
    expect(controller.selectedItem, 2);
    expect(reports, isEmpty);
  });

  testWidgets('a controller the app passes stands on the value from the '
      'first frame, and outlives the wheel', (tester) async {
    final controller = FixedExtentScrollController();
    final reports = <int>[];
    await tester.pumpWidget(
      _app(
        _Host(
          reports: reports,
          start: 16,
          count: 20,
          scrollController: controller,
        ),
      ),
    );
    expect(controller.selectedItem, 16);
    expect(
      tester.getCenter(find.text('16')).dy,
      closeTo(tester.getCenter(find.byType(RawGlassWheel)).dy, 0.5),
    );
    await tester.pumpWidget(_app(const SizedBox()));
    expect(controller.hasClients, isFalse);
    await tester.pumpWidget(
      _app(_Host(reports: reports, start: 6, scrollController: controller)),
    );
    expect(controller.selectedItem, 6);
    expect(reports, isEmpty);
    controller.dispose();
  });

  testWidgets('a controller the app swaps in keeps the row the wheel shows', (
    tester,
  ) async {
    final first = FixedExtentScrollController(initialItem: 4);
    final second = FixedExtentScrollController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final reports = <int>[];
    await tester.pumpWidget(
      _app(_Host(reports: reports, start: 4, scrollController: first)),
    );
    await tester.pumpWidget(
      _app(_Host(reports: reports, start: 4, scrollController: second)),
    );
    expect(first.hasClients, isFalse);
    expect(second.selectedItem, 4);
    await tester.pumpWidget(
      _app(_Host(reports: reports, start: 4)),
    );
    expect(second.hasClients, isFalse);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('4')).dy,
      closeTo(tester.getCenter(find.byType(RawGlassWheel)).dy, 0.5),
    );
    expect(reports, isEmpty);
  });

  testWidgets('a looping wheel has no end: driven 10 000 rows back it shows '
      'the row, and a turn back over its first row counts a lap', (
    tester,
  ) async {
    final reports = <int>[];
    final rows = <(int, int)>[];
    final focus = await _focused(tester);
    final controller = FixedExtentScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        _Host(
          reports: reports,
          rows: rows,
          looping: true,
          focusNode: focus,
          scrollController: controller,
        ),
      ),
    );
    await tester.pump();
    controller.jumpToItem(-10000);
    await tester.pump();
    expect(find.text('0'), findsWidgets);
    expect(controller.selectedItem % 10, 0);
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(controller.selectedItem, -10001);
    expect(rows, [(9, -1)]);
    expect(reports, [9]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(rows.last, (0, 1));
    expect(reports, [9, 0]);
  });

  testWidgets('a finger dragging the wheel shows dragged until it lifts; a '
      'touch that does not move past the slop does not', (tester) async {
    final states = WidgetStatesController({WidgetState.selected});
    addTearDown(states.dispose);
    final reports = <int>[];
    await tester.pumpWidget(
      _app(_Host(reports: reports, statesController: states)),
    );
    final center = tester.getCenter(find.byType(RawGlassWheel));
    final tap = await tester.startGesture(center);
    await tap.moveBy(const Offset(0, -4));
    await tester.pump();
    expect(states.value, {WidgetState.selected});
    await tap.up();
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(center);
    for (var i = 0; i < 3; i++) {
      await drag.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(states.value, {WidgetState.selected, WidgetState.dragged});
    await drag.up();
    await tester.pump();
    expect(states.value, {WidgetState.selected});
    await tester.pumpAndSettle();
  });
}
