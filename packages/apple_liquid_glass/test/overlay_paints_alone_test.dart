import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'paint_probe.dart';

// An app whose own ground stands under its navigator, as a wallpaper does,
// in the layer the navigator's overlay paints in: whatever moves on the
// overlay without a layer of its own paints the ground again, and glass
// reads all that lies on it anew.
class _Ground() {
  int paints = 0;

  Widget app(Widget home) => WidgetsApp(
    color: const Color(0xFF000000),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassTestScope(
      child: GlassToaster(
        child: CustomPaint(painter: PaintProbe(() => paints++), child: child),
      ),
    ),
    home: home,
  );
}

void main() {
  testWidgets('a menu leaves the ground under the navigator as it was '
      'painted while a finger slides on it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final ground = _Ground();
    await tester.pumpWidget(
      ground.app(
        Align(
          alignment: const Alignment(0, -0.6),
          child: GlassMenuAnchor(
            menuChildren: [
              for (final title in const ['Copy', 'Share', 'Rename'])
                GlassMenuItem(title: title, onPressed: () {}),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('More'));
    await tester.settleMotion();
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Copy')),
    );
    await tester.pump(glassPumpStep);
    final painted = ground.paints;
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(1, 4));
      await tester.pump(glassPumpStep);
    }
    expect(ground.paints, painted);
    await finger.up();
    await tester.settleMotion();
  });

  testWidgets('a hint leaves the ground under the navigator as it was '
      'painted while it comes in', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final ground = _Ground();
    await tester.pumpWidget(
      ground.app(
        const Center(
          child: GlassTooltip(
            message: 'New letter',
            child: SizedBox.square(dimension: 44),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(GlassTooltip)));
    var painted = -1;
    var frames = 0;
    for (var i = 0; i < 120; i++) {
      await tester.pump(glassPumpStep);
      if (find.text('New letter').evaluate().isEmpty) continue;
      if (painted < 0) painted = ground.paints;
      frames++;
    }
    expect(frames, greaterThan(20));
    expect(ground.paints, painted);
  });

  testWidgets(
    'the loupe leaves the ground under the navigator as it was painted while '
    'it follows the finger',
    (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final ground = _Ground();
      final controller = TextEditingController(text: 'Hello wide world');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ground.app(
          Center(
            child: SizedBox(
              width: 300,
              child: GlassTextField(controller: controller),
            ),
          ),
        ),
      );
      final text = tester.getRect(find.byType(EditableText));
      await tester.tapAt(text.centerRight - const Offset(2, 0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      final finger = await tester.startGesture(
        text.centerLeft + const Offset(30, 0),
      );
      for (var i = 0; i < 90; i++) {
        await tester.pump(glassPumpStep);
      }
      expect(
        find.byWidgetPredicate(
          (widget) => widget is GlassSurface && widget.role == GlassRole.lens,
        ),
        findsOneWidget,
      );
      final painted = ground.paints;
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(2, 0));
        await tester.pump(glassPumpStep);
      }
      expect(ground.paints, painted);
      await finger.up();
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('a toast leaves the app under it as it was painted while it '
      'comes in and a finger drags it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final ground = _Ground();
    late BuildContext page;
    await tester.pumpWidget(
      ground.app(
        Builder(
          builder: (context) {
            page = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    showGlassToast(
      context: page,
      builder: (context, toast) => const GlassToast(title: Text('Saved')),
    );
    await tester.pump();
    final painted = ground.paints;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(ground.paints, painted, reason: 'the entry');
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Saved')),
    );
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(0, 2));
      await tester.pump(glassPumpStep);
    }
    expect(ground.paints, painted, reason: 'the drag');
    await finger.up();
    await tester.pump(GlassToaster.duration);
    await tester.settleMotion();
  });

  testWidgets('bars leave the ground under the navigator as it was painted '
      'while a page scrolls under them and a button is pressed', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final ground = _Ground();
    await tester.pumpWidget(
      ground.app(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Page'),
            largeTitle: const Text('Page'),
            trailing: [
              GlassBarItem(label: const Text('Add'), onPressed: () {}),
            ],
          ),
          toolbar: GlassToolbar(
            items: [
              GlassBarItem(label: const Text('Edit'), onPressed: () {}),
            ],
          ),
          child: ListView.builder(
            itemCount: 60,
            itemBuilder: (context, i) =>
                SizedBox(height: 60, child: Text('Row $i')),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    final painted = ground.paints;
    final finger = await tester.startGesture(const Offset(200, 500));
    for (var i = 0; i < 40; i++) {
      await finger.moveBy(const Offset(0, -6));
      await tester.pump(glassPumpStep);
    }
    await finger.up();
    await tester.settleMotion();
    expect(ground.paints, painted, reason: 'the scroll');
    final press = await tester.startGesture(
      tester.getCenter(find.text('Edit')),
    );
    for (var i = 0; i < 20; i++) {
      await press.moveBy(const Offset(1, 0));
      await tester.pump(glassPumpStep);
    }
    await press.cancel();
    await tester.settleMotion();
    expect(ground.paints, painted, reason: 'the press');
  });
}
