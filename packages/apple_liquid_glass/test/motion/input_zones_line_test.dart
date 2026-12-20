import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/stamps.dart';

/// Writes the phases of the touch it follows.
final class _Follows() extends Interaction {
  final List<String> heard = [];

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        heard.add('down');
      case PointerMoveInput():
        heard.add('move');
      case PointerUpInput():
        heard.add('up');
      case PointerCancelInput():
        heard.add('cancel');
      default:
    }
    return InteractionUpdate.none;
  }
}

/// One zone over the whole of [child].
Widget _zone(
  List<Interaction> interactions,
  Listenable frames, {
  required Widget child,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: InputZones<int>(
    zones: [InputZone(id: 0, interactions: interactions)],
    frameOf: (id) => const InputZoneFrame(Rect.fromLTWH(0, 0, 800, 600)),
    frames: frames,
    child: child,
  ),
);

void main() {
  late ValueNotifier<int> frames;
  setUp(() => frames = ValueNotifier(0));
  tearDown(() => frames.dispose());

  Future<TestGesture> pull(WidgetTester tester, int points) async {
    final gesture = await tester.startGesture(const Offset(200, 300));
    for (var i = 0; i < points; i++) {
      await gesture.moveBy(const Offset(0, -1));
      await tester.pump();
    }
    return gesture;
  }

  testWidgets('a scroll view inside the zones that passes its slop on the '
      'same move takes the touch from a zone, as from a region', (
    tester,
  ) async {
    final drag = DragInteraction(
      axis: Axis.vertical,
      slop: 12,
      contendsWithControls: true,
      global: true,
    );
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _zone(
        [drag],
        frames,
        child: ListView.builder(
          controller: scroll,
          itemCount: 100,
          itemBuilder: (context, i) => const SizedBox(height: 50),
        ),
      ),
    );
    final gesture = await pull(tester, 40);
    expect(drag.dragged, isFalse);
    expect(scroll.offset, greaterThan(0));
    await gesture.up();
  });

  testWidgets('the zones stamp a touch on the clock of the motions around '
      'them', (tester) async {
    final clock = ManualMotionClock(start: 5);
    double? started;
    final drag = DragInteraction(
      axis: Axis.vertical,
      slop: 12,
      onStart: (details) => started = details.time,
    );
    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: _zone([drag], frames, child: const SizedBox.expand()),
      ),
    );
    final gesture = await pull(tester, 20);
    await gesture.up();
    expect(started, 5);
  });

  testWidgets('the zones keep their clock while a zone waits for a second '
      'tap, and take a swapped one once idle', (tester) async {
    final stamps = Stamps();
    final interactions = [stamps, TapInteraction(count: 2)];
    Widget under(MotionClock clock) => MotionClockScope(
      clock: clock,
      child: _zone(interactions, frames, child: const SizedBox.expand()),
    );
    await tester.pumpWidget(under(ShiftedClock(100)));
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpWidget(under(ShiftedClock(200)));
    await tester.tapAt(const Offset(200, 300));
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(200, 300));
    expect(stamps.times, [100, 100, 100, 100, 200, 200]);
  });

  testWidgets('a key typed while a zone holds the clock is stamped on it', (
    tester,
  ) async {
    final typed = <double>[];
    final interactions = [TapInteraction(count: 2)];
    final controller = InputZonesController<int>();
    addTearDown(controller.dispose);
    Widget under(MotionClock clock) => MotionClockScope(
      clock: clock,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: InputZones<int>(
          zones: [InputZone(id: 0, interactions: interactions)],
          frameOf: (id) => const InputZoneFrame(Rect.fromLTWH(0, 0, 800, 600)),
          frames: frames,
          controller: controller,
          onType: (zone, character, time) {
            typed.add(time);
            return true;
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpWidget(under(ShiftedClock(100)));
    controller.requestFocus(0);
    await tester.pump();
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpWidget(under(ShiftedClock(200)));
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyK), isTrue);
    await tester.tapAt(const Offset(200, 300));
    await tester.pump(const Duration(seconds: 1));
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyK), isTrue);
    expect(typed, [100, 200]);
  });

  testWidgets("a host's rebuild that changes what a zone says shows the "
      'cursor it resolves to under a resting mouse', (tester) async {
    Widget host({required bool selected}) => Directionality(
      textDirection: TextDirection.ltr,
      child: InputZones<int>(
        zones: [
          InputZone(
            id: 0,
            interactions: [PressInteraction()],
            states: {if (selected) WidgetState.selected},
            mouseCursor: WidgetStateMouseCursor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
            ),
          ),
        ],
        frameOf: (id) => const InputZoneFrame(Rect.fromLTWH(0, 0, 800, 600)),
        frames: frames,
        child: const SizedBox.expand(),
      ),
    );
    await tester.pumpWidget(host(selected: false));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(200, 300));
    await tester.pump();
    MouseCursor active() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1)!;
    expect(active(), SystemMouseCursors.basic);
    await tester.pumpWidget(host(selected: true));
    await tester.pump();
    expect(active(), SystemMouseCursors.click);
  });

  testWidgets("actsAt answers for a zone's box as for a region's: a control "
      'that activates or adjusts, not one that only drags', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            SizedBox(
              height: 100,
              child: InputZones<int>(
                zones: [
                  InputZone(id: 0, interactions: [PressInteraction()]),
                  InputZone(id: 1, interactions: [DragInteraction()]),
                ],
                frameOf: (id) =>
                    InputZoneFrame(Rect.fromLTWH(id * 100.0, 0, 100, 100)),
                frames: frames,
                child: const SizedBox.expand(),
              ),
            ),
            SizedBox(
              height: 100,
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: InputRegion(
                      interactions: [PressInteraction()],
                      child: const SizedBox.expand(),
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: InputRegion(
                      interactions: [DragInteraction()],
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    bool acts(Offset at) => tester
        .hitTestOnBinding(at)
        .path
        .any((entry) => InputRegion.actsAt(entry.target));
    expect(acts(const Offset(50, 50)), isTrue);
    expect(acts(const Offset(150, 50)), isFalse);
    expect(acts(const Offset(50, 150)), isTrue);
    expect(acts(const Offset(150, 150)), isFalse);
  });

  testWidgets('zones that share an id fail on the first build too', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: InputZones<int>(
          zones: const [InputZone(id: 0), InputZone(id: 0)],
          frameOf: (id) => const InputZoneFrame(Rect.fromLTWH(0, 0, 80, 40)),
          frames: frames,
          child: const SizedBox.expand(),
        ),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => error.message,
        'message',
        'Every zone of an InputZones has its own id.',
      ),
    );
  });

  testWidgets('a zone disabled under a finger leaves the host its touch, and '
      'the next touch starts anew', (tester) async {
    final host = _Follows();
    final row = _Follows();
    final enabled = ValueNotifier(true);
    addTearDown(enabled.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ValueListenableBuilder(
          valueListenable: enabled,
          builder: (context, on, child) => InputZones<int>(
            zones: [
              InputZone(id: 0, interactions: [row], enabled: on),
            ],
            frameOf: (id) =>
                const InputZoneFrame(Rect.fromLTWH(0, 0, 800, 600)),
            frames: frames,
            interactions: [host],
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(200, 300));
    await tester.pump();
    enabled.value = false;
    await tester.pump();
    expect(row.heard, ['down', 'cancel']);
    await gesture.moveBy(const Offset(0, 5));
    await gesture.up();
    await tester.pump();
    expect(host.heard, ['down', 'move', 'up']);

    host.heard.clear();
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    expect(host.heard, ['down', 'up']);
    expect(row.heard, ['down', 'cancel']);
  });
}
