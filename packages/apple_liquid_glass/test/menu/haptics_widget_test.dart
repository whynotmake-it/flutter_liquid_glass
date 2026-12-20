import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _titles = ['Copy', 'Share', 'Rename', 'Delete'];

Widget _app(MotionHapticPlayer haptics, {bool on = true}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => MotionHapticScope(
    player: haptics,
    enabled: on,
    child: GlassTestScope(child: child!),
  ),
  home: Align(
    alignment: const Alignment(0, -0.6),
    child: GlassMenuAnchor(
      menuChildren: [
        for (final title in _titles)
          GlassMenuItem(title: title, onPressed: () {}),
      ],
      builder: (context, controller, child) => GlassButton(
        key: const Key('button'),
        onPressed: controller.open,
        child: const Text('More'),
      ),
    ),
  ),
);

Future<void> _slide(
  WidgetTester tester,
  TestGesture gesture,
  Offset from,
  Offset to,
) async {
  for (var i = 1; i <= 10; i++) {
    await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
    await tester.pump(glassPumpStep);
  }
}

void main() {
  final haptics = MotionHapticRecorder();

  setUp(haptics.clear);

  testWidgets('the finger that held the button open clicks once for every '
      'row it slides onto', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(haptics));
    final button = find.byKey(const Key('button'));
    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pumpMotionFrames(30);
    expect(find.text('Rename'), findsOneWidget);
    await _slide(
      tester,
      gesture,
      tester.getCenter(button),
      tester.getCenter(find.text('Rename')),
    );
    final clicks = haptics.played.length;
    expect(clicks, greaterThanOrEqualTo(2));
    expect(haptics.played.toSet(), {MotionHaptic.selection});
    await gesture.up();
    await tester.pumpMotionFrames(30);
  });

  testWidgets('a new finger on the open menu clicks for every row it slides '
      'onto, and nothing plays where haptics are off', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final on in [true, false]) {
      haptics.clear();
      await tester.pumpWidget(_app(haptics, on: on));
      await tester.tap(find.byKey(const Key('button')));
      await tester.settleMotion();
      expect(find.text('Copy'), findsOneWidget);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Copy')),
      );
      await tester.pump(glassPumpStep);
      await _slide(
        tester,
        gesture,
        tester.getCenter(find.text('Copy')),
        tester.getCenter(find.text('Delete')),
      );
      await gesture.up();
      await tester.settleMotion();
      if (on) {
        expect(haptics.played, hasLength(greaterThanOrEqualTo(3)));
        expect(haptics.played.toSet(), {MotionHaptic.selection});
      } else {
        expect(haptics.played, isEmpty);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpMotionFrames(10);
    }
  });
}
