import 'dart:math' as math;

import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/home.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/gallery.dart';

// Every page of the gallery on every renderer: each component the catalog
// lists and each tab beside it opens, comes to rest, shows all of itself
// and closes, with nothing thrown and nothing overflowing (an overflow is
// reported as an exception too).
//
// A page rests when its motion does (`settleMotion`), except the pages
// below, which move for as long as they show: on them `settleMotion` and
// the kit's actions that end with it would wait out their timeout, so they
// rest on a second of frames instead.
const _movesForever = <Object, String>{
  'Activity indicator': 'its indicators spin while they show',
  GalleryTab.glass: 'its first stage sweeps a bar to and fro behind glass',
};

void main() {
  for (final renderer in GalleryRenderer.values) {
    group(renderer.title, () {
      for (final (_, _, title, _, _) in ComponentsPage.all) {
        testWidgets(title, (tester) async {
          final cell = '$title on ${renderer.title}';
          final moves = _movesForever.containsKey(title);
          await launchGallery(tester, renderer: renderer);
          await openComponent(tester, title);
          expect(componentPage, findsOneWidget, reason: cell);
          await _rest(tester, cell, moves: moves);
          await _walk(tester, componentScroll, cell, moves: moves);
          await _walkLevels(
            tester,
            tester.widget<BenchPage>(componentPage),
            cell,
          );
          await tester.popGlassPage();
          expect(componentPage, findsNothing, reason: cell);
          expect(tester.takeException(), isNull, reason: cell);
        });
      }
      for (final tab in GalleryTab.values) {
        if (tab == GalleryTab.components) continue;
        testWidgets('the ${tab.name} tab', (tester) async {
          final cell = 'the ${tab.name} tab on ${renderer.title}';
          final moves = _movesForever.containsKey(tab);
          await launchGallery(tester, renderer: renderer);
          if (moves) {
            await tester.tapAt(tester.getCenter(find.glassTab(tab.name)));
          } else {
            await tester.selectGlassTab(tab.name);
          }
          await _rest(tester, cell, moves: moves);
          await _walk(tester, find.byType(Scrollable), cell, moves: moves);
          await tester.selectGlassTab(GalleryTab.components.name);
          expect(find.byType(ComponentsPage), findsOneWidget, reason: cell);
          expect(tester.takeException(), isNull, reason: cell);
        });
      }
    });
  }
}

Future<void> _rest(
  WidgetTester tester,
  String cell, {
  required bool moves,
}) async {
  if (moves) {
    await tester.pumpMotionFrames(60);
  } else {
    await tester.settleMotion();
  }
  expect(tester.takeException(), isNull, reason: cell);
}

// Builds the component as each level of its [bench], as it stands and then
// taken apart, read right to left, with the largest text and no motion.
Future<void> _walkLevels(
  WidgetTester tester,
  BenchPage bench,
  String cell,
) async {
  for (final worn in const [
    <String>[],
    ['Right to left', 'Largest text', 'Reduce Motion'],
  ]) {
    for (final trait in worn) {
      await turnKnob(tester, trait);
    }
    if (worn.isNotEmpty && bench.parts.isNotEmpty) {
      tester.semantics.tap(find.semantics.byLabel('X-ray'));
      await frames(tester, 10);
    }
    for (final level in bench.levels) {
      if (bench.levels.length > 1) await buildAs(tester, level.title);
      expect(
        tester.takeException(),
        isNull,
        reason: '$cell as ${level.title}, ${worn.join(', ')}',
      );
    }
  }
}

// Jumps [scrollables]' first, the page's own scroll, down a viewport at a
// time to its end, so every part of the page is built, laid out and drawn.
Future<void> _walk(
  WidgetTester tester,
  Finder scrollables,
  String cell, {
  required bool moves,
}) async {
  final position = tester.state<ScrollableState>(scrollables.first).position;
  for (var step = 0; step < 200; step++) {
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo(
      math.min(
        position.pixels + position.viewportDimension * 0.8,
        position.maxScrollExtent,
      ),
    );
    await frames(tester, 2);
    expect(tester.takeException(), isNull, reason: cell);
  }
  expect(position.pixels, position.maxScrollExtent, reason: cell);
  await _rest(tester, cell, moves: moves);
}
