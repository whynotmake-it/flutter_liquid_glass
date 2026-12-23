import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [count] frames of 16 ms, whether or not anything still moves.
Future<void> frames(WidgetTester tester, [int count = 60]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(glassPumpStep);
  }
}

/// The centre on the screen of the semantics node [finder] finds.
///
/// A bar item is read from its zone, whose node stands where the item is
/// drawn.
Offset centerOf(WidgetTester tester, Finder finder) {
  final node = tester.getSemantics(finder);
  var rect = node.rect;
  for (SemanticsNode? at = node; at != null; at = at.parent) {
    if (at.transform case final transform?) {
      rect = MatrixUtils.transformRect(transform, rect);
    }
  }
  return rect.center / tester.view.devicePixelRatio;
}

/// Pumps the gallery drawn by [renderer] in an iPhone 17 Pro's window, or
/// an 11 inch iPad Pro's for [iPad], in portrait unless [landscape], and
/// returns its settings to change.
Future<ValueNotifier<GallerySettings>> launchGallery(
  WidgetTester tester, {
  GalleryRenderer renderer = GalleryRenderer.flat,
  bool iPad = false,
  bool landscape = false,
}) async {
  final scale = iPad ? 2.0 : 3.0;
  final portrait = iPad ? const Size(1032, 1376) : const Size(402, 874);
  tester.view.physicalSize = (landscape ? portrait.flipped : portrait) * scale;
  tester.view.devicePixelRatio = scale;
  tester.view.padding = iPad
      ? const FakeViewPadding(top: 32 * 2, bottom: 20 * 2)
      : const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  final settings = ValueNotifier(GallerySettings(renderer: renderer));
  addTearDown(settings.dispose);
  await tester.pumpWidget(GalleryApp(notifier: settings));
  await frames(tester, 30);
  return settings;
}

/// Scrolls [scroll] until [target] stands clear of the bars: down the page
/// while the target is not built, then from the top again.
Future<void> bring(WidgetTester tester, Finder target, Finder scroll) async {
  for (var i = 0; i < 80; i++) {
    final y = target.evaluate().isEmpty ? null : tester.getCenter(target).dy;
    if (y != null && y > 220 && y < 640) break;
    final up = y == null ? i >= 30 && i < 60 : y <= 220;
    await tester.drag(scroll, Offset(0, up ? 300 : -140));
    await frames(tester, 20);
  }
  await frames(tester, 30);
}

/// The scrollables inside the page of type [page].
Finder scrollOf(Type page) =>
    find.descendant(of: find.byType(page), matching: find.byType(Scrollable));

/// Opens the component the catalog lists as [title]: brings its row into
/// view and taps it.
Future<void> openComponent(WidgetTester tester, String title) async {
  final row = find.descendant(
    of: find.byType(ComponentsPage),
    matching: find.text(title),
  );
  await bring(tester, row, scrollOf(ComponentsPage).first);
  await tester.tap(row);
  await frames(tester, 90);
}

/// The page of a component.
final componentPage = find.byWidgetPredicate((widget) => widget is BenchPage);

/// The name the open component's page carries.
String componentName(WidgetTester tester) =>
    tester.widget<BenchPage>(componentPage).name;

/// What scrolls on the open component's page: its panel.
final componentScroll = find
    .descendant(
      of: find.byKey(BenchPage.panelKey),
      matching: find.byType(Scrollable),
    )
    .first;

/// Brings [target] on the open component's page into view: the stage is in
/// view as it is, and the panel jumps, since it starts halfway down the
/// window, where a drag has no room.
Future<void> bringOnPage(WidgetTester tester, Finder target) async {
  final onStage = find.descendant(
    of: find.byKey(BenchPage.stageKey),
    matching: target,
  );
  if (onStage.evaluate().isNotEmpty) return;
  final position = tester.state<ScrollableState>(componentScroll).position;
  if (target.evaluate().isEmpty) position.jumpTo(position.minScrollExtent);
  await tester.pump();
  while (target.evaluate().isEmpty &&
      position.pixels < position.maxScrollExtent) {
    position.jumpTo(
      math.min(position.pixels + 200, position.maxScrollExtent),
    );
    await tester.pump();
  }
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await frames(tester, 30);
}

/// The button of the open page that reads [label]: a level's card, a knob, a
/// trait or a ground.
Finder benchButton(String label) => find.byWidgetPredicate(
  (widget) => widget is GlassButton && widget.semanticLabel == label,
);

/// Turns the open page's knob [label].
Future<void> turnKnob(WidgetTester tester, String label) async {
  final knob = benchButton(label);
  await bringOnPage(tester, knob);
  await tester.tap(knob);
  await frames(tester, 30);
  expect(tester.takeException(), isNull, reason: label);
}

/// Builds the open page's component as its level called [title], whose card
/// may stand past the end of the row.
Future<void> buildAs(WidgetTester tester, String title) async {
  final card = benchButton('Built as $title');
  final cards = find.descendant(
    of: find.byKey(BenchPage.panelKey),
    matching: find.byType(ListView),
  );
  await bringOnPage(tester, cards);
  final position = tester
      .state<ScrollableState>(
        find.descendant(of: cards, matching: find.byType(Scrollable)).first,
      )
      .position;
  if (card.evaluate().isEmpty) position.jumpTo(position.minScrollExtent);
  await tester.pump();
  while (card.evaluate().isEmpty &&
      position.pixels < position.maxScrollExtent) {
    position.jumpTo(
      math.min(position.pixels + 100, position.maxScrollExtent),
    );
    await tester.pump();
  }
  await Scrollable.ensureVisible(tester.element(card), alignment: 0.5);
  await frames(tester, 10);
  await tester.tap(card);
  await frames(tester, 30);
  expect(tester.takeException(), isNull, reason: title);
}

/// Pops the component's page, which leaves the catalog on top.
Future<void> closeComponent(WidgetTester tester) async {
  Navigator.of(tester.element(componentPage)).pop();
  await frames(tester, 90);
}
