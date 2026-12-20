import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassRenderer renderer = const FlatGlassRenderer(),
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: GlassScope(
    renderer: renderer,
    child: Center(child: child),
  ),
);

void main() {
  for (final (name, renderer) in [
    ('flat', const FlatGlassRenderer()),
    ('liquid', const LiquidGlassRenderer()),
  ]) {
    testWidgets('$name: a glass button still lifts frame by frame', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          GlassButton(onPressed: () {}, child: const Text('Go')),
          renderer: renderer,
        ),
      );
      GlassFrame body() =>
          tester.widget<GlassSurface>(find.byType(GlassSurface)).frame!.value;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassButton)),
      );
      await tester.pump(glassPumpStep);
      var last = body().scaleX;
      for (var i = 0; i < 6; i++) {
        await tester.pump(glassPumpStep);
        final scale = body().scaleX;
        expect(scale, greaterThan(last), reason: 'frame $i');
        last = scale;
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(body(), const GlassFrame());
    });
  }

  var presses = 0;
  void press() => presses++;
  for (final (name, button) in [
    (
      'a plain button',
      GlassButton.plain(onPressed: press, child: const Text('Go')),
    ),
    (
      'a gray button',
      GlassButton.gray(onPressed: press, child: const Text('Go')),
    ),
    (
      'a raw button that draws its label alone',
      RawGlassButton(
        onPressed: press,
        builder: (context, details) => details.label,
        child: const Text('Go'),
      ),
    ),
  ]) {
    testWidgets('after a press, $name asks for no frame once its dim is '
        'drawn', (tester) async {
      await tester.pumpWidget(_app(button));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      final before = presses;
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Go')),
      );
      await tester.pumpMotionFrames(6);
      await gesture.up();
      await tester.pump(glassPumpStep);
      expect(presses, before + 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  }

  testWidgets('a glass button under a MotionTraitsOverride presses on its '
      'traits: it glows but does not lift under Reduce Motion, and lifts '
      'once the override lets go', (tester) async {
    Widget button({required bool reduce}) => _app(
      MotionTraitsOverride(
        reduceMotion: reduce,
        child: GlassButton(onPressed: () {}, child: const Text('Go')),
      ),
    );
    GlassFrame body() =>
        tester.widget<GlassSurface>(find.byType(GlassSurface)).frame!.value;
    Future<GlassFrame> held() async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GlassButton)),
      );
      await tester.pumpMotionFrames(12);
      final frame = body();
      await gesture.up();
      await tester.pumpAndSettle();
      return frame;
    }

    await tester.pumpWidget(button(reduce: true));
    final reduced = await held();
    expect(reduced.scaleX, 1);
    expect(reduced.glow, isNotNull);

    await tester.pumpWidget(button(reduce: false));
    final full = await held();
    expect(full.scaleX, greaterThan(1.01));
  });
}
