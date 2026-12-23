import 'dart:ui';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = Size(120, 44);

/// Draws flat glass and keeps the frames of every surface it builds.
final class const _Recording(final List<ValueListenable<GlassFrame>> seen)
    extends GlassRenderer {
  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
    seen.add(details.frame);
    return const FlatGlassRenderer().buildSurface(context, details);
  }
}

Widget _app(
  GlassRenderer renderer,
  Widget child, {
  bool reduceMotion = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MotionTraitsOverride(
    reduceMotion: reduceMotion,
    child: GlassScope(
      renderer: renderer,
      child: Center(child: child),
    ),
  ),
);

GlassFrame _islandFrame(WidgetTester tester) => tester
    .widget<GlassSurface>(
      find.descendant(
        of: find.byType(GlassIsland),
        matching: find.byType(GlassSurface),
      ),
    )
    .frame!
    .value;

/// The scales a [RawGlassButton]'s body draws at over a held touch, from
/// the frame of the touch, and how often the button pressed after the
/// release, inside [wrap].
Future<(List<double>, int)> _buttonPress(
  WidgetTester tester,
  Widget Function(Widget button) wrap,
) async {
  ValueListenable<GlassFrame>? body;
  var presses = 0;
  await tester.pumpWidget(
    _app(
      const FlatGlassRenderer(),
      wrap(
        RawGlassButton(
          onPressed: () => presses++,
          builder: (context, details) {
            body = details.body;
            return GlassSurface.live(frame: details.body, child: details.label);
          },
          child: const SizedBox(width: 120, height: 44),
        ),
      ),
    ),
  );
  final gesture = await tester.startGesture(
    tester.getCenter(find.byType(RawGlassButton)),
  );
  final scales = <double>[];
  for (var i = 0; i < 12; i++) {
    await tester.pump(glassPumpStep);
    scales.add(body!.value.scaleX);
  }
  await gesture.up();
  await tester.pump(glassPumpStep);
  final pressed = presses;
  await tester.pumpAndSettle(glassPumpStep);
  return (scales, pressed);
}

void main() {
  late List<ValueListenable<GlassFrame>> seen;
  late GlassRenderer renderer;

  setUp(() {
    seen = [];
    renderer = _Recording(seen);
  });

  GlassFrame drawn() => seen.last.value;

  group('GlassSurface.interactive', () {
    testWidgets('lifts and glows under a touch and settles back after it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          renderer,
          const GlassSurface.interactive(
            child: SizedBox(width: 120, height: 44),
          ),
        ),
      );
      expect(drawn(), const GlassFrame());
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassSurface)),
      );
      await tester.pumpMotionFrames(20);
      final lifted = drawn();
      expect(lifted.scaleX, greaterThan(1));
      expect(lifted.scaleY, greaterThan(1));
      expect(lifted.glow, isNotNull);
      await gesture.up();
      await tester.pumpAndSettle(glassPumpStep);
      expect(drawn(), const GlassFrame());
    });

    testWidgets('a still surface stays still under the same touch', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          renderer,
          const GlassSurface(child: SizedBox(width: 120, height: 44)),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassSurface)),
      );
      await tester.pumpMotionFrames(20);
      expect(drawn(), const GlassFrame());
      await gesture.up();
    });

    testWidgets('leans toward a finger that drags off its edge', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          renderer,
          const GlassSurface.interactive(
            child: SizedBox(width: 120, height: 44),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(GlassSurface));
      final gesture = await tester.startGesture(center);
      await tester.pumpMotionFrames(5);
      for (var i = 1; i <= 10; i++) {
        await gesture.moveTo(center + Offset(15.0 * i, 0));
        await tester.pump(glassPumpStep);
      }
      await tester.pumpMotionFrames(30);
      final rect = drawn().rect!;
      expect(rect.size, _size);
      expect(rect.center.dx, greaterThan(_size.width / 2));
      expect(rect.center.dy, moreOrLessEquals(_size.height / 2));
      expect(drawn().scaleX, greaterThan(drawn().scaleY));
      await gesture.up();
      await tester.pumpAndSettle(glassPumpStep);
      expect(drawn(), const GlassFrame());
    });

    testWidgets('a button in it takes its tap while the surface lifts', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          renderer,
          GlassSurface.interactive(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox(width: 120, height: 44),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassSurface)),
      );
      await tester.pumpMotionFrames(20);
      expect(drawn().scaleX, greaterThan(1));
      await gesture.up();
      await tester.pump();
      expect(taps, 1);
      await tester.pumpAndSettle(glassPumpStep);
      expect(drawn(), const GlassFrame());
    });

    testWidgets('a glass button in it presses and lifts as it does alone', (
      tester,
    ) async {
      final (alone, pressedAlone) = await _buttonPress(tester, (b) => b);
      expect(alone.last, greaterThan(1));
      expect(pressedAlone, 1);
      final (inside, pressedInside) = await _buttonPress(
        tester,
        (b) => GlassSurface.interactive(child: b),
      );
      expect(inside, alone);
      expect(pressedInside, 1);
    });

    testWidgets('leaves its content to accessibility and adds no action', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          renderer,
          const GlassSurface.interactive(child: Text('Now playing')),
        ),
      );
      final data = tester
          .getSemantics(find.bySemanticsLabel('Now playing'))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isFalse);
      expect(data.hasAction(SemanticsAction.longPress), isFalse);
      semantics.dispose();
    });

    testWidgets('under Reduce Motion it glows and never lifts', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          renderer,
          const GlassSurface.interactive(
            child: SizedBox(width: 120, height: 44),
          ),
          reduceMotion: true,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassSurface)),
      );
      await tester.pumpMotionFrames(20);
      final frame = drawn();
      expect(frame.scaleX, 1);
      expect(frame.scaleY, 1);
      expect(frame.rect, isNull);
      expect(frame.glow, isNotNull);
      await gesture.up();
      await tester.pumpAndSettle(glassPumpStep);
    });

    testWidgets('a scroll that takes the touch lets it settle while the '
        'finger stays down', (tester) async {
      await tester.pumpWidget(
        _app(
          renderer,
          SizedBox(
            width: 200,
            height: 300,
            child: ListView(
              children: const [
                GlassSurface.interactive(
                  child: SizedBox(width: 120, height: 44),
                ),
                SizedBox(height: 1000),
              ],
            ),
          ),
        ),
      );
      final start = tester.getCenter(find.byType(GlassSurface));
      final gesture = await tester.startGesture(start);
      await tester.pumpMotionFrames(10);
      expect(drawn().scaleX, greaterThan(1));
      for (var i = 1; i <= 8; i++) {
        await gesture.moveTo(start - Offset(0, 6.0 * i));
        await tester.pump(glassPumpStep);
      }
      await tester.pumpMotionFrames(90);
      expect(drawn(), const GlassFrame());
      await gesture.up();
      await tester.pumpAndSettle(glassPumpStep);
    });
  });

  group('GlassIsland', () {
    for (final interactive in [true, false]) {
      testWidgets(
        interactive
            ? 'an interactive island lifts and glows under a touch'
            : 'a plain island stays still under a touch',
        (tester) async {
          await tester.pumpWidget(
            _app(
              const FlatGlassRenderer(),
              GlassContainer(
                child: GlassIsland(
                  interactive: interactive,
                  child: const SizedBox(width: 120, height: 44),
                ),
              ),
            ),
          );
          expect(_islandFrame(tester), const GlassFrame());
          final gesture = await tester.startGesture(
            tester.getCenter(find.byType(GlassIsland)),
          );
          await tester.pumpMotionFrames(20);
          final frame = _islandFrame(tester);
          expect(frame.scaleX > 1, interactive);
          expect(frame.glow != null, interactive);
          await gesture.up();
          await tester.pumpAndSettle(glassPumpStep);
          expect(_islandFrame(tester), const GlassFrame());
        },
      );
    }

    testWidgets('a glass button on an interactive island presses and lifts '
        'as it does alone', (tester) async {
      final (alone, _) = await _buttonPress(tester, (b) => b);
      final (inside, presses) = await _buttonPress(
        tester,
        (b) => GlassContainer(
          child: GlassIsland(interactive: true, child: b),
        ),
      );
      expect(inside, alone);
      expect(presses, 1);
    });
  });
}
