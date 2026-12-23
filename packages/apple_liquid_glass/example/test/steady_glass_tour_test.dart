// Run with `flutter test --enable-impeller --enable-flutter-gpu`; glass is
// fake otherwise and the test skips.
//
// Glass drawn from an image of its copy looks like the copy drawn in the
// frame: when a read lets go of its image, the glass does not step. Each
// flow of the gallery runs twice, every read drawn in the frame and then as
// the plan decides, and a frame where the two stand apart is a flicker.
@Tags(['macos_pixels'])
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/gallery.dart';
import 'support/steady_glass.dart';

// A sheet shows the rim of glass under it drawn at the pixels of its own copy,
// four of the screen's, from an image, and at finer ones in the frame: over
// the top of a button's rim the two stand 4 levels apart at rest
// (nested_share_switch_test in the renderer), and 5 where the button moved
// along with its page from where its image was drawn.
const _underSheetBound = 5;

// How far a finger scrolls a page between two frames, in points: 48 pixels,
// whole ones of the copies, six of the screen's each, and of their levels.
// Glass on the page moves along with it as it was drawn, and between those
// pixels it stands further from glass drawn anew where it is:
// ground_ride_test in the renderer holds how far.
const double _scrollStep = 16;

void main() {
  SceneCaptureBinding();
  setUpAll(precacheGlass);

  testWidgets('a sheet over the tab bar holds still while the page behind '
      'it scrolls', (tester) async {
    final flickers = await glassFlickers(tester, (frame) async {
      await launchGallery(tester, renderer: GalleryRenderer.liquid);
      unawaited(
        showGlassSheet<void>(
          context: tester.element(find.byType(ComponentsPage)),
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          largestUndimmedDetent: GlassSheetDetent.medium,
          builder: (context) => const SizedBox.expand(),
        ),
      );
      await frames(tester, 120);
      for (final (start, step) in const [
        (Offset(201, 260), Offset(0, -_scrollStep)),
        (Offset(201, 120), Offset(0, _scrollStep)),
      ]) {
        final finger = await tester.startGesture(start);
        for (var i = 0; i < 12; i++) {
          await finger.moveBy(step);
          await frame();
        }
        await finger.moveBy(step);
        await finger.up();
        for (var i = 0; i < 140; i++) {
          await frame();
        }
      }
    }, bound: _underSheetBound);
    expect(flickers, isEmpty, reason: flickers.join('\n'));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('the bars hold still over a page scrolling under them', (
    tester,
  ) async {
    final flickers = await glassFlickers(tester, (frame) async {
      await launchGallery(tester, renderer: GalleryRenderer.liquid);
      for (final step in const [
        Offset(0, -_scrollStep),
        Offset(0, _scrollStep),
      ]) {
        final finger = await tester.startGesture(const Offset(201, 520));
        for (var i = 0; i < 18; i++) {
          await finger.moveBy(step);
          await frame();
        }
        await finger.up();
        for (var i = 0; i < 90; i++) {
          await frame();
        }
      }
    });
    expect(flickers, isEmpty, reason: flickers.join('\n'));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  // The finger holds the lens rather than drags it: a test's clock counts
  // from 1970, where a second's fraction rounds to a quarter of a
  // microsecond, and a drag's speed made of it carries the lens a tenth of a
  // point apart between the two runs.
  testWidgets("a slider's lens in a menu over a sheet looks the same from the "
      'frame and from images', (tester) async {
    final flickers = await glassFlickers(tester, (frame) async {
      await launchGallery(tester, renderer: GalleryRenderer.liquid);
      await openComponent(tester, 'Menu');
      final opener = find.textContaining('Mist ');
      await bringOnPage(tester, opener);
      await tester.tap(opener);
      await frames(tester);
      final track = tester.getRect(find.byType(GlassSlider).last);
      final finger = await tester.startGesture(
        Offset(track.left + track.width * 0.4, track.center.dy),
      );
      for (var i = 0; i < 30; i++) {
        await frame();
      }
      await finger.up();
    });
    expect(flickers, isEmpty, reason: flickers.join('\n'));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);
}
