import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/selector_motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/seen_at.dart';

const _ms = Duration(milliseconds: 1);

/// A momentary control of three segments 100 points wide, whose look keeps
/// the stock lens and hands its details to the test.
final class _Momentary() {
  final picked = <String>[];
  GlassSelectorDetails? details;

  GlassFrame get lens => details!.lens.value;

  Widget control() => GlassSegmentedControl<String>.momentary(
    autofocus: true,
    segments: const [
      GlassSegment(value: 'a', label: Text('A')),
      GlassSegment(value: 'b', label: Text('B')),
      GlassSegment(value: 'c', label: Text('C')),
    ],
    onChanged: picked.add,
    style: GlassSegmentedControl.styleFrom(
      builder: (context, details) {
        this.details = details;
        return details.items(lens: GlassSelectorLens(details: details));
      },
    ),
  );
}

Widget _app(Widget child) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(
    child: Center(child: SizedBox(width: 300, child: child)),
  ),
);

Iterable<double> _dimmed(WidgetTester tester) => tester.layers
    .whereType<OpacityLayer>()
    .map((layer) => layer.alpha! / 255)
    .where((alpha) => alpha < 1);

SelectorMotion _motion() {
  final motion = SelectorMotionInternal.create(
    kind: GlassSelectorMotion.segmented,
    selected: 0,
    isSelectable: (_) => true,
    onEvent: (_) {},
  );
  final geometry = const SegmentedSelectorLayout().geometry(
    362,
    (size) => size,
    const [30, 30, 30],
  );
  motion.layout(
    0,
    geometry,
    {for (final (i, slot) in geometry.slots.indexed) i: slot},
    shift: Offset.zero,
    mirrored: false,
  );
  return motion;
}

/// The lens's (shown, scale) [motion] shows at [t].
(double, double) _lensAt(SelectorMotion motion, double t) {
  final seen = motion.seenAt(t);
  return (seen.lensShown, seen.lensScale);
}

void main() {
  test('a flash fades the lens in and grows it on the samples at 0, 67 and '
      '167 ms, and it is gone in one frame at 0.2 s (iOS 27.2 simulator, '
      'segmented API passport)', () {
    final motion = _motion();
    motion.flash(1, 2);
    expect(motion.lens!.selected, 2);
    final (alpha0, scale0) = _lensAt(motion, 1);
    expect(alpha0, closeTo(0.02, 0.02));
    expect(scale0, closeTo(0.88, 0.005));
    final (alpha67, scale67) = _lensAt(motion, 1.067);
    expect(alpha67, closeTo(0.64, 0.02));
    expect(scale67, closeTo(0.96, 0.005));
    final (alpha167, scale167) = _lensAt(motion, 1.167);
    expect(alpha167, closeTo(0.99, 0.02));
    expect(scale167, closeTo(1.0, 0.005));
    expect(_lensAt(motion, 1.199).$1, 1);
    expect(_lensAt(motion, 1.2).$1, 0);
    expect(_lensAt(motion, 2.3), (0, 1));
  });

  test('a second flash starts over: the first one does not cut it', () {
    final motion = _motion();
    motion.flash(1, 0);
    motion.flash(1.1, 1);
    expect(motion.lens!.selected, 1);
    expect(_lensAt(motion, 1.1).$1, closeTo(0, 0.001));
    expect(_lensAt(motion, 1.2).$1, closeTo(0.84, 0.01));
    expect(_lensAt(motion, 1.299).$1, 1);
    expect(_lensAt(motion, 1.3).$1, 0);
  });

  group('a momentary control', () {
    testWidgets('flashes its lens on the samples at 0, 67 and 167 ms, and the '
        'lens is gone at 0.2 s with the finger held 1.1 s (iOS 27.2 '
        'simulator, segmented API passport)', (tester) async {
      final control = _Momentary();
      await tester.pumpWidget(_app(control.control()));
      expect(control.lens.opacity, 0);
      final touch = await tester.startGesture(tester.getCenter(find.text('B')));
      await tester.pump();
      const rest = 100 - 2 * 2.0;
      expect(control.lens.rect!.center.dx, 150);
      expect(control.lens.opacity, closeTo(0.02, 0.02));
      expect(control.lens.rect!.width / rest, closeTo(0.88, 0.005));
      await tester.pump(_ms * 67);
      expect(control.lens.opacity, closeTo(0.64, 0.02));
      expect(control.lens.rect!.width / rest, closeTo(0.96, 0.005));
      await tester.pump(_ms * 100);
      expect(control.lens.opacity, closeTo(0.99, 0.02));
      expect(control.lens.rect!.width / rest, closeTo(1, 0.005));
      await tester.pump(_ms * 32);
      expect(control.lens.opacity, 1);
      await tester.pump(_ms);
      expect(control.lens.opacity, 0);
      await tester.pump(_ms * 900);
      expect(control.lens.opacity, 0);
      await touch.up();
      await tester.pump(glassPumpStep);
      expect(control.picked, ['b']);
      expect(control.lens.opacity, 0);
    });

    testWidgets('the clock brings the frame the lens leaves in on its own', (
      tester,
    ) async {
      final control = _Momentary();
      await tester.pumpWidget(_app(control.control()));
      final touch = await tester.startGesture(tester.getCenter(find.text('B')));
      await tester.pumpAndSettle(_ms * 10);
      expect(control.lens.opacity, 0);
      await touch.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a momentary layout asserts that it shows no selection', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          RawGlassSelector(
            itemCount: 2,
            selectedIndex: 0,
            onChanged: (_) {},
            layout: const SegmentedSelectorLayout(momentary: true),
            itemBuilder: (context, item) => const SizedBox(),
            builder: (context, details) => details.items(),
          ),
        ),
      );
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('does not dim the label under the finger', (tester) async {
      final control = _Momentary();
      await tester.pumpWidget(_app(control.control()));
      final touch = await tester.startGesture(tester.getCenter(find.text('C')));
      await tester.pumpMotionFrames(40);
      expect(_dimmed(tester), isEmpty);
      await touch.up();
      await tester.pumpAndSettle();
    });

    testWidgets('in a vertical list: a touch the list takes calls nothing; a '
        'touch held still calls once at 0.15 s, before its release, and the '
        'list no longer scrolls under it', (tester) async {
      final control = _Momentary();
      final scroll = ScrollController(initialScrollOffset: 100);
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        _app(
          SizedBox(
            height: 400,
            child: ListView(
              controller: scroll,
              children: [
                const SizedBox(height: 200),
                control.control(),
                const SizedBox(height: 1000),
              ],
            ),
          ),
        ),
      );
      var b = tester.getCenter(find.text('B'));
      final swipe = await tester.startGesture(b);
      for (var i = 1; i <= 6; i++) {
        await swipe.moveTo(b + Offset(0, 5.0 * i));
        await tester.pump(glassPumpStep);
      }
      await swipe.up();
      await tester.pump(glassPumpStep);
      expect(control.picked, isEmpty);
      expect(scroll.offset, lessThan(100));

      await tester.pumpAndSettle();
      final offset = scroll.offset;
      b = tester.getCenter(find.text('B'));
      final hold = await tester.startGesture(b);
      for (var i = 0; i < 14; i++) {
        await tester.pump(_ms * 10);
      }
      expect(control.picked, isEmpty);
      await tester.pump(_ms * 10);
      await tester.pump(_ms * 10);
      expect(control.picked, ['b']);
      expect(control.lens.opacity, lessThan(0.3));
      for (var i = 0; i < 4; i++) {
        await tester.pump(_ms * 10);
      }
      for (var i = 1; i <= 6; i++) {
        await hold.moveTo(b + Offset(0, 5.0 * i));
        await tester.pump(glassPumpStep);
      }
      expect(scroll.offset, offset);
      await hold.up();
      await tester.pumpAndSettle();
      expect(control.picked, ['b']);
      expect(scroll.offset, offset);
    });

    testWidgets("under a pan that contends with controls, as a sheet's does: "
        'the call comes at the down, the pan then takes the touch, and the '
        'lens leaves at 0.2 s with no second call', (tester) async {
      final control = _Momentary();
      var pulled = 0.0;
      final pan = DragInteraction(
        axis: Axis.vertical,
        slop: 12,
        contendsWithControls: true,
        onUpdate: (details) => pulled = details.translation.dy,
      );
      await tester.pumpWidget(
        _app(InputRegion(interactions: [pan], child: control.control())),
      );
      final b = tester.getCenter(find.text('B'));
      final touch = await tester.startGesture(b);
      expect(control.picked, ['b']);
      for (var i = 1; i <= 6; i++) {
        await touch.moveTo(b + Offset(0, 10.0 * i));
        await tester.pump(glassPumpStep);
      }
      expect(pulled, greaterThan(0));
      await tester.pump(_ms * 200);
      expect(control.lens.opacity, 0);
      await touch.up();
      await tester.pumpAndSettle();
      expect(control.picked, ['b']);
    });

    testWidgets('Space flashes the focused segment on the same curve; the '
        'arrows only move the focus', (tester) async {
      final control = _Momentary();
      await tester.pumpWidget(_app(control.control()));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(glassPumpStep);
      expect(control.picked, isEmpty);
      expect(control.lens.opacity, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(control.picked, ['b']);
      await tester.pump();
      expect(control.lens.opacity, closeTo(0.02, 0.02));
      await tester.pump(_ms * 67);
      expect(control.lens.rect!.center.dx, 150);
      expect(control.lens.opacity, closeTo(0.64, 0.02));
      expect(control.lens.rect!.width / 96, closeTo(0.96, 0.005));
      await tester.pump(_ms * 133);
      expect(control.lens.opacity, 0);
    });
  });
}
