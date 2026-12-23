import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/greenhouse/greenhouse_page.dart';
import 'package:apple_liquid_glass_example/greenhouse/pour_button.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/gallery.dart';

// The showcase screen, opened from the top of the catalog.
void main() {
  Future<void> open(WidgetTester tester, {bool iPad = false}) async {
    await launchGallery(tester, iPad: iPad, renderer: GalleryRenderer.liquid);
    await tester.tap(find.bySemanticsLabel('Open Greenhouse'));
    await frames(tester, 90);
    expect(find.byType(GreenhousePage), findsOneWidget);
  }

  int percent(WidgetTester tester) => int.parse(
    tester
        .widgetList<Text>(find.textContaining('%'))
        .map((text) => text.data!)
        .first
        .replaceAll('%', ''),
  );

  Future<void> pour(WidgetTester tester) async {
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PourButton)),
    );
    await frames(tester, 40);
    await finger.up();
    await frames(tester);
  }

  testWidgets('it opens over the whole app and closes back to the catalog, '
      'on a phone and on an iPad', (tester) async {
    for (final iPad in [false, true]) {
      await open(tester, iPad: iPad);
      expect(
        tester.getSize(find.byType(GreenhousePage)),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
      await tester.tapAt(centerOf(tester, find.bySemanticsLabel('Close')));
      await frames(tester, 90);
      expect(find.byType(GreenhousePage), findsNothing);
      expect(find.byType(ComponentsPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('water pours while the button is held, the log has it, and '
      'Undo takes it back', (tester) async {
    await open(tester);
    final before = percent(tester);
    await pour(tester);
    final after = percent(tester);
    expect(after, greaterThan(before + 10));
    await frames(tester, 30);
    expect(percent(tester), after);

    await tester.tap(find.text('Undo'));
    await frames(tester, 90);
    expect(percent(tester), before);

    await pour(tester);
    await tester.tap(find.bySemanticsLabel('Care log'));
    await frames(tester, 90);
    expect(find.text('Just now'), findsOneWidget);
  });

  testWidgets('a screen reader, which cannot hold, pours a glass', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final before = percent(tester);
    tester.semantics.tap(find.semantics.byLabel('Water'));
    await frames(tester, 90);
    expect(percent(tester), before + 15);
    semantics.dispose();
  });

  testWidgets('a pill grows into its card while the others gather beside '
      'it, and night turns every control dark', (tester) async {
    await open(tester);
    final heat = find.byIcon(CupertinoIcons.thermometer);
    final from = tester.getCenter(heat);
    await tester.tap(find.byIcon(CupertinoIcons.sun_max_fill));
    await frames(tester, 90);
    expect(find.byType(GlassSlider), findsOneWidget);
    expect(tester.getCenter(heat).dx, greaterThan(from.dx + 100));

    Brightness brightness() =>
        GlassTraits.of(tester.element(find.byType(PourButton))).brightness;
    expect(brightness(), Brightness.light);
    await tester.tap(find.byType(GlassSwitch));
    await frames(tester, 90);
    expect(brightness(), Brightness.dark);

    await tester.tap(find.text('Light'));
    await frames(tester, 90);
    expect(find.byType(GlassSlider), findsNothing);
    expect(tester.getCenter(heat), from);
  });
}
