import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _Control({
  required final bool enabled,
  required final List<Set<WidgetState>> builds,
  final bool selected = false,
  final WidgetStatesController? statesController,
  final FocusNode? focusNode,
  final List<void>? controlBuilds,
}) extends StatefulWidget {
  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState() extends State<_Control> with ControlStates<_Control> {
  final List<Interaction> _press = [PressInteraction(onTap: (_) {})];

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  Widget build(BuildContext context) {
    widget.controlBuilds?.add(null);
    return InputRegion(
      interactions: _press,
      enabled: widget.enabled,
      states: {if (widget.selected) WidgetState.selected},
      statesController: widgetStates,
      focusNode: widget.focusNode,
      child: withStates((context, states) {
        widget.builds.add(states);
        return const SizedBox(width: 80, height: 40);
      }),
    );
  }
}

Widget _app(Widget child) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => Center(child: child),
);

void main() {
  testWidgets('a look below its region shows what the control says in its '
      'first build and in the build that changes it, one build each', (
    tester,
  ) async {
    final builds = <Set<WidgetState>>[];
    await tester.pumpWidget(
      _app(_Control(enabled: false, selected: true, builds: builds)),
    );
    expect(builds.single, {WidgetState.disabled, WidgetState.selected});

    await tester.pumpWidget(_app(_Control(enabled: true, builds: builds)));
    expect(builds, hasLength(2));
    expect(builds.last, isEmpty);
  });

  testWidgets('input changes rebuild the look, not the control', (
    tester,
  ) async {
    final builds = <Set<WidgetState>>[];
    final controlBuilds = <void>[];
    await tester.pumpWidget(
      _app(
        _Control(enabled: true, builds: builds, controlBuilds: controlBuilds),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SizedBox).last),
    );
    await tester.pump();
    expect(builds.last, {WidgetState.pressed});
    await gesture.up();
    await tester.pump();
    expect(builds.last, isEmpty);
    expect(controlBuilds, hasLength(1));
  });

  testWidgets('a disabled control is never hovered, and one enabled under '
      'a resting mouse is hovered after the frame that enables it', (
    tester,
  ) async {
    final builds = <Set<WidgetState>>[];
    final controller = WidgetStatesController();
    addTearDown(controller.dispose);
    Widget control({required bool enabled}) => _app(
      _Control(enabled: enabled, builds: builds, statesController: controller),
    );
    await tester.pumpWidget(control(enabled: true));
    final center = tester.getCenter(find.byType(SizedBox).last);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(center);
    await tester.pump();
    expect(controller.value, {WidgetState.hovered});

    await tester.pumpWidget(control(enabled: false));
    expect(controller.value, {WidgetState.disabled});
    await mouse.moveTo(center + const Offset(2, 0));
    await tester.pump();
    expect(controller.value, {WidgetState.disabled});

    final count = builds.length;
    await tester.pumpWidget(control(enabled: true));
    expect(builds, hasLength(count + 1));
    expect(builds.last, isEmpty);
    expect(controller.value, {WidgetState.hovered});
    await tester.pump();
    expect(builds.last, {WidgetState.hovered});

    await tester.pumpWidget(control(enabled: false));
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    await tester.pumpWidget(control(enabled: true));
    await tester.pump();
    expect(controller.value, isEmpty);
  });

  testWidgets('a keyboard-focused control that is disabled loses its focus '
      'ring in the same build', (tester) async {
    final builds = <Set<WidgetState>>[];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Widget control({required bool enabled}) => _app(
      _Control(enabled: enabled, builds: builds, focusNode: focus),
    );
    await tester.pumpWidget(control(enabled: true));
    focus.requestFocus();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(builds.last, {WidgetState.focused});

    final count = builds.length;
    await tester.pumpWidget(control(enabled: false));
    expect(builds, hasLength(count + 1));
    expect(builds.last, {WidgetState.disabled});
  });

  testWidgets('a given controller keeps the states the app writes to it: '
      'the region writes only its own', (tester) async {
    final builds = <Set<WidgetState>>[];
    await tester.pumpWidget(_app(_Control(enabled: true, builds: builds)));
    final given = WidgetStatesController();
    addTearDown(given.dispose);
    given.update(WidgetState.error, true);
    await tester.pumpWidget(
      _app(_Control(enabled: false, builds: builds, statesController: given)),
    );
    expect(given.value, {WidgetState.error, WidgetState.disabled});
    expect(builds.last, {WidgetState.error, WidgetState.disabled});
  });

  testWidgets('a state the app sets before the region mounts survives the '
      'mount, and one set later survives a hover and a press', (tester) async {
    final builds = <Set<WidgetState>>[];
    final given = WidgetStatesController({WidgetState.error});
    addTearDown(given.dispose);
    await tester.pumpWidget(
      _app(_Control(enabled: true, builds: builds, statesController: given)),
    );
    expect(given.value, {WidgetState.error});
    expect(builds.single, {WidgetState.error});

    given.update(WidgetState.scrolledUnder, true);
    final center = tester.getCenter(find.byType(SizedBox).last);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(center);
    await tester.pump();
    expect(given.value, {
      WidgetState.error,
      WidgetState.scrolledUnder,
      WidgetState.hovered,
    });

    final touch = await tester.startGesture(center);
    await tester.pump();
    expect(given.value, {
      WidgetState.error,
      WidgetState.scrolledUnder,
      WidgetState.hovered,
      WidgetState.pressed,
    });
    await touch.up();
    await tester.pump();
    expect(given.value, {
      WidgetState.error,
      WidgetState.scrolledUnder,
      WidgetState.hovered,
    });
    expect(builds.last, given.value);
  });

  testWidgets("a state the control stops declaring goes, and the app's "
      'stay', (tester) async {
    final builds = <Set<WidgetState>>[];
    final given = WidgetStatesController({WidgetState.error});
    addTearDown(given.dispose);
    await tester.pumpWidget(
      _app(
        _Control(
          enabled: true,
          selected: true,
          builds: builds,
          statesController: given,
        ),
      ),
    );
    expect(given.value, {WidgetState.error, WidgetState.selected});

    await tester.pumpWidget(
      _app(_Control(enabled: true, builds: builds, statesController: given)),
    );
    expect(given.value, {WidgetState.error});
    expect(builds.last, {WidgetState.error});
  });

  testWidgets('a state the region owns that the app writes is written over '
      'at the next change', (tester) async {
    final builds = <Set<WidgetState>>[];
    final given = WidgetStatesController();
    addTearDown(given.dispose);
    await tester.pumpWidget(
      _app(_Control(enabled: true, builds: builds, statesController: given)),
    );
    given.update(WidgetState.pressed, true);
    expect(given.value, {WidgetState.pressed});

    await tester.pumpWidget(
      _app(_Control(enabled: false, builds: builds, statesController: given)),
    );
    expect(given.value, {WidgetState.disabled});
  });
}
