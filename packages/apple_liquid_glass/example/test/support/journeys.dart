import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/home.dart';
import 'package:apple_liquid_glass_example/motion/motion_page.dart';
import 'package:apple_liquid_glass_example/search_page.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gallery.dart';

/// Flows a user takes through the gallery's top tier, each on the kit's
/// actions and each checked by what shows after it: a sheet dragged
/// between its detents and away, a menu item picked, a search entered and
/// closed, a tab switched, list rows deleted and reordered.
///
/// [onDevice] when a device's engine draws them
/// (integration_test/journeys_device_test.dart): there the gallery wears
/// liquid glass, as the device runs that follow these flows measure it;
/// the host draws it flat, as the gallery's other tests do.
void journeysTests({required bool onDevice}) {
  final renderer = onDevice ? GalleryRenderer.liquid : GalleryRenderer.flat;

  testWidgets('a sheet rises to its medium detent, is dragged to the large '
      'one and back, and dragged away', (tester) async {
    await launchGallery(tester, renderer: renderer);
    await openComponent(tester, 'Sheet');
    await tester.tap(find.text('Open the sheet'));
    await tester.settleMotion();
    final title = find.text('Plants');
    expect(title, findsOneWidget);
    expect(
      GlassSheet.of(tester.element(title)).detent,
      GlassSheetDetent.medium,
    );
    final medium = tester.getTopLeft(title).dy;

    await tester.dragGlassSheet(title, -300);
    expect(GlassSheet.of(tester.element(title)).detent, GlassSheetDetent.large);
    expect(tester.getTopLeft(title).dy, lessThan(medium - 100));

    await tester.dragGlassSheet(title, 300);
    expect(
      GlassSheet.of(tester.element(title)).detent,
      GlassSheetDetent.medium,
    );
    expect(tester.getTopLeft(title).dy, moreOrLessEquals(medium, epsilon: 1));

    await tester.dragGlassSheetAway(title);
    expect(title, findsNothing);
    expect(find.text('Open the sheet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a menu item picked runs its action and closes the menu, and '
      'the menu shows what it changed when it opens again', (tester) async {
    await launchGallery(tester, renderer: renderer);
    await openComponent(tester, 'Menu');
    final anchor = find.text('Open the menu');
    await tester.pickGlassMenuItem(anchor, 'Favorite');
    expect(find.text('Compost'), findsNothing);

    await tester.pickGlassMenuItem(anchor, 'Unfavorite');
    expect(find.text('Compost'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a search entered from the tab bar lists what matches, and '
      'cleared it lists everything again', (tester) async {
    await _search(tester, renderer);
    await tester.clearGlassField(find.byType(GlassSearchField));
    expect(
      find.descendant(
        of: find.byType(GallerySearchPage),
        matching: find.text('Switch'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a search closed leaves the search tab for the catalog',
    (tester) async {
      await _search(tester, renderer);
      await tester.closeGlassSearch();
      expect(find.byType(GallerySearchPage), findsNothing);
      expect(find.byType(ComponentsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('switching tabs shows the other tab, and switching back finds '
      'the catalog where it was left', (tester) async {
    await launchGallery(tester, renderer: renderer);
    final row = find.descendant(
      of: find.byType(ComponentsPage),
      matching: find.text('Sheet'),
    );
    await bring(tester, row, scrollOf(ComponentsPage).first);
    final top = tester.getTopLeft(row).dy;

    await tester.selectGlassTab(GalleryTab.motion.name);
    expect(find.byType(MotionPage), findsOneWidget);
    expect(row, findsNothing);

    await tester.selectGlassTab(GalleryTab.components.name);
    expect(find.byType(MotionPage), findsNothing);
    expect(tester.getTopLeft(row).dy, top);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in editing a list row is reordered by its grip', (
    tester,
  ) async {
    await _editTasks(tester, renderer);
    final water = find.glassListRow(_tasks[0]);
    await tester.reorderGlassRow(water, tester.getSize(water).height);
    double top(String task) => tester.getTopLeft(find.glassListRow(task)).dy;
    expect(top(_tasks[1]), lessThan(top(_tasks[0])));
    expect(top(_tasks[0]), lessThan(top(_tasks[2])));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'in editing a list row is deleted from its minus',
    (tester) async {
      await _editTasks(tester, renderer);
      final repot = find.glassListRow(_tasks[1]);
      await tester.deleteGlassRow(repot);
      expect(repot, findsNothing);
      expect(
        tester.getTopLeft(find.glassListRow(_tasks[0])).dy,
        lessThan(tester.getTopLeft(find.glassListRow(_tasks[2])).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

// Picks [option] on the gallery's knob [label], a segmented control in a
// row of the component's page.
Future<void> _chooseKnob(
  WidgetTester tester,
  String label,
  String option,
) async {
  final knob = find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byWidgetPredicate(
      (widget) => widget is GlassSegmentedControl,
    ),
  );
  await bringOnPage(tester, find.text(label));
  await bringOnPage(tester, knob);
  final segment = tester
      .widget<GlassSegmentedControl<Object?>>(knob)
      .segments
      .firstWhere(
        (segment) => switch (segment.label) {
          Text(:final data) => data == option,
          _ => false,
        },
      );
  await tester.selectGlassSegment(knob, segment.value);
}

const _tasks = ['Water the monstera', 'Repot the jade', 'Wipe the leaves'];

// Opens the gallery's search tab and looks for a class name.
Future<void> _search(WidgetTester tester, GalleryRenderer renderer) async {
  await launchGallery(tester, renderer: renderer);
  await tester.openGlassSearch();
  final results = find.byType(GallerySearchPage);
  expect(results, findsOneWidget);
  await tester.enterGlassText(find.byType(GlassSearchField), 'glassstepper');
  expect(
    find.descendant(of: results, matching: find.text('Stepper')),
    findsOneWidget,
  );
  expect(
    find.descendant(of: results, matching: find.text('Switch')),
    findsNothing,
  );
}

// Opens the List component with its tasks in editing, in view.
Future<void> _editTasks(WidgetTester tester, GalleryRenderer renderer) async {
  await launchGallery(tester, renderer: renderer);
  await openComponent(tester, 'List');
  await _chooseKnob(tester, 'Editing', 'Delete');
  await bringOnPage(tester, find.glassListRow(_tasks[1]));
}
