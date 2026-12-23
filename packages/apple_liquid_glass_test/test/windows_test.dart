import 'dart:ui';

import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/media.dart';

void main() {
  late Size defaultSize;
  late Size defaultDisplay;

  testWidgets('apply lays the view out as the window: its size, safe area, '
      'pixel ratio, fold and display', (tester) async {
    defaultSize = tester.view.physicalSize;
    defaultDisplay = tester.view.display.size;
    GlassTestWindows.duoInnerHalfOpen.apply(tester);
    final media = await mediaOf(tester);
    expect(media.size, const Size(951, 669));
    expect(media.devicePixelRatio, 3);
    expect(media.padding, const EdgeInsets.only(right: 84, bottom: 34));
    expect(media.viewPadding, const EdgeInsets.only(right: 84, bottom: 34));
    expect(
      media.displayFeatures.single.bounds,
      const Rect.fromLTWH(455.5, 0, 40, 669),
    );
    expect(tester.view.display.size, const Size(951, 669) * 3);
  });

  testWidgets('the view is as flutter_test made it again in the next test', (
    tester,
  ) async {
    expect(tester.view.physicalSize, defaultSize);
    expect(tester.view.display.size, defaultDisplay);
    expect(tester.view.viewPadding.right, 0);
    expect(tester.view.displayFeatures, isEmpty);
  });

  testWidgets('an iPad window lies on a larger display, at a pixel ratio of '
      '2', (tester) async {
    GlassTestWindows.iPadWindowSmallest.apply(tester);
    final media = await mediaOf(tester);
    expect(media.size, const Size(375, 486));
    expect(media.devicePixelRatio, 2);
    expect(tester.view.display.size, const Size(1032, 1376) * 2);
  });

  test('a window equals one built from its fields at run time, hash code '
      'included, and no window that differs in one field', () {
    const window = GlassTestWindows.duoInnerHalfOpen;
    GlassTestWindow copy({
      String? name,
      Size? size,
      EdgeInsets? padding,
      Size? display,
      double? devicePixelRatio,
      List<DisplayFeature>? displayFeatures,
    }) => GlassTestWindow(
      name ?? window.name,
      size: size ?? window.size,
      padding: padding ?? window.padding,
      display: display ?? window.display,
      devicePixelRatio: devicePixelRatio ?? window.devicePixelRatio,
      displayFeatures: displayFeatures ?? [...window.displayFeatures],
    );

    final built = copy();
    expect(built, isNot(same(window)));
    expect(built, window);
    expect(built.hashCode, window.hashCode);
    for (final other in [
      copy(name: 'other'),
      copy(size: const Size(951, 670)),
      copy(padding: EdgeInsets.zero),
      copy(display: window.display * 2),
      copy(devicePixelRatio: 2),
      copy(displayFeatures: []),
    ]) {
      expect(other, isNot(window));
    }
    const sized = GlassTestWindow('402 x 874', size: Size(402, 874));
    expect(sized.display, sized.size);
    expect(sized, isNot(GlassTestWindows.iPhone));
    expect(
      GlassTestWindows.all.toSet(),
      hasLength(GlassTestWindows.all.length),
    );
  });
}
