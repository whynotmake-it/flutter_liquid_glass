import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/components/slider_page.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/gallery.dart';

// The slider's bench pushed over the catalog on an iPhone 17 Pro in
// portrait, or an 11 inch iPad Pro for [iPad].
Future<void> _openSlider(WidgetTester tester, {bool iPad = false}) async {
  final scale = iPad ? 2.0 : 3.0;
  tester.view.physicalSize =
      (iPad ? const Size(1032, 1376) : const Size(402, 874)) * scale;
  tester.view.devicePixelRatio = scale;
  tester.view.padding = iPad
      ? const FakeViewPadding(top: 32 * 2, bottom: 20 * 2)
      : const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const GalleryApp());
  await frames(tester, 30);
  GlassTabStack.of(
    tester.element(find.byType(ComponentsPage)),
  ).push(const GlassPage(title: 'Slider', child: SliderPage()));
  await frames(tester, 90);
}

final _slider = find.descendant(
  of: find.byKey(BenchPage.stageKey),
  matching: find.byType(GlassSlider),
);

final _panel = find.descendant(
  of: find.descendant(
    of: componentPage,
    matching: find.byType(PresentationContext),
  ),
  matching: find.byType(CustomScrollView),
);

Future<void> _press(WidgetTester tester, IconData icon) async {
  final knob = find.ancestor(
    of: find.byIcon(icon),
    matching: find.byType(GlassButton),
  );
  await bringOnPage(tester, knob);
  await tester.tap(knob);
  await tester.pump();
}

void main() {
  testWidgets('a finger on the slider builds the slider and its previews '
      'again, and nothing else of the page', (tester) async {
    await _openSlider(tester);
    final track = tester.getRect(_slider);
    final value = tester.widget<GlassSlider>(_slider).value;
    final gesture = await tester.startGesture(
      Offset(track.left + track.width * value, track.center.dy),
    );
    await frames(tester, 30);
    final built = <Type>[];
    debugOnRebuildDirtyWidget = (element, _) =>
        built.add(element.widget.runtimeType);
    try {
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-6, 0));
        await tester.pump(glassPumpStep);
      }
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    await gesture.up();
    await frames(tester);
    expect(tester.widget<GlassSlider>(_slider).value, lessThan(value));
    expect(built, contains(GlassSlider));
    expect(built, isNot(contains(GlassButton)));
    expect(built, isNot(contains(GlassNavigationBar)));
    expect(built, isNot(contains(GlassPageScaffold)));
  });

  testWidgets('on a phone the slider stands above a glass sheet that never '
      'covers it, at rest from the first frame', (tester) async {
    await _openSlider(tester);
    final sheet = GlassSheet.of(tester.element(_panel));
    expect(sheet.detent, GlassSheetDetent.medium);
    final resting = tester.getRect(_panel).top;
    await tester.pump(glassPumpStep);
    expect(tester.getRect(_panel).top, resting);

    for (final detent in sheet.detents) {
      sheet.animateTo(detent);
      await frames(tester);
      expect(
        tester.getRect(_panel).top,
        greaterThanOrEqualTo(tester.getRect(_slider).bottom),
        reason: '$detent',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('with the sheet up the slider still drags, and a knob in the '
      'sheet changes it in the same frame', (tester) async {
    await _openSlider(tester);
    final sheet = GlassSheet.of(tester.element(_panel));
    sheet.animateTo(sheet.detents.last);
    await frames(tester);

    final before = tester.widget<GlassSlider>(_slider).value;
    final track = tester.getRect(_slider);
    await tester.dragFrom(
      Offset(track.left + track.width * before, track.center.dy),
      const Offset(-120, 0),
    );
    await frames(tester);
    expect(tester.widget<GlassSlider>(_slider).value, lessThan(before));

    expect(tester.widget<GlassSlider>(_slider).minimumValueLabel, isNull);
    await _press(tester, CupertinoIcons.speaker_2_fill);
    expect(tester.widget<GlassSlider>(_slider).minimumValueLabel, isNotNull);

    await bringOnPage(tester, find.text('Five stops'));
    await tester.tap(find.text('Five stops'));
    await tester.pump();
    expect(tester.widget<GlassSlider>(_slider).ticks, 5);
    expect(tester.takeException(), isNull);
  });

  testWidgets("the bar's back button leaves the page, sheet and all", (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _openSlider(tester);
    tester.semantics.tap(find.semantics.byLabel('Back'));
    await frames(tester, 90);
    expect(componentPage, findsNothing);
    expect(find.byType(ComponentsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('on an iPad the panel is a column at the trailing side, the '
      'slider beside it', (tester) async {
    await _openSlider(tester, iPad: true);
    final page = tester.getRect(componentPage);
    final panel = tester.getRect(_panel);
    expect(panel.right, moreOrLessEquals(page.right - 25, epsilon: 0.5));
    expect(panel.width, moreOrLessEquals(580, epsilon: 0.5));
    expect(panel.top, greaterThanOrEqualTo(tester.getRect(_slider).bottom));
    await _press(tester, CupertinoIcons.speaker_2_fill);
    expect(tester.widget<GlassSlider>(_slider).minimumValueLabel, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
