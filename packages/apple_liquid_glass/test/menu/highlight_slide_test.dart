import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The rect the open menu's highlight paints, in its card's content.
Rect? _highlight(WidgetTester tester) {
  final painters = find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint &&
        widget.painter.runtimeType.toString() == '_HighlightPainter',
  );
  for (final element in painters.evaluate()) {
    final box = element.renderObject! as RenderCustomPaint;
    final recorder = _Recorder();
    box.painter!.paint(recorder, box.size);
    if (recorder.rect != null) return recorder.rect;
  }
  return null;
}

class _Recorder() implements Canvas {
  Rect? rect;

  @override
  void drawRRect(RRect rrect, Paint paint) => rect = rrect.outerRect;

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets('the highlight slides from row to row on a 0.12 s spring '
      '(menu button passport)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: Center(
          child: GlassMenuAnchor(
            menuChildren: [
              for (final title in ['Copy', 'Share', 'Rename'])
                GlassMenuItem(title: title, onPressed: () {}),
            ],
            builder: (context, controller, child) => GlassButton(
              key: const Key('button'),
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('button'))),
    );
    await tester.pumpMotionFrames(30);
    await gesture.moveTo(tester.getCenter(find.text('Copy')));
    await tester.pumpMotionFrames(30);
    final copy = _highlight(tester)!;
    await gesture.moveTo(tester.getCenter(find.text('Share')));
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    final between = _highlight(tester)!;
    await tester.pumpMotionFrames(30);
    final share = _highlight(tester)!;
    expect(share.top, greaterThan(copy.top));
    expect(between.top, greaterThan(copy.top));
    expect(between.top, lessThan(share.top));
    expect(share.height, copy.height);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('painting the highlight starts no slide: the same frames give '
      'the same rect whether or not a paint came between the touch and the '
      'frame', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<Rect> slide({required bool paintsEarly}) async {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        GlassTestApp(
          home: Center(
            child: GlassMenuAnchor(
              menuChildren: [
                for (final title in ['Copy', 'Share', 'Rename'])
                  GlassMenuItem(title: title, onPressed: () {}),
              ],
              builder: (context, controller, child) => GlassButton(
                key: const Key('button'),
                onPressed: controller.open,
                child: const Text('More'),
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('button'))),
      );
      await tester.pumpMotionFrames(30);
      await gesture.moveTo(tester.getCenter(find.text('Copy')));
      await tester.pumpMotionFrames(30);
      await gesture.moveTo(tester.getCenter(find.text('Share')));
      if (paintsEarly) _highlight(tester);
      await tester.pump(glassPumpStep);
      await tester.pump(glassPumpStep);
      final rect = _highlight(tester)!;
      await gesture.up();
      await tester.pumpAndSettle();
      return rect;
    }

    final quiet = await slide(paintsEarly: false);
    final painted = await slide(paintsEarly: true);
    expect(painted, quiet);
  });
}
