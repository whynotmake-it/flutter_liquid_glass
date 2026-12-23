import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/glass/glass_page.dart';
import 'package:apple_liquid_glass_example/greenhouse/greenhouse_page.dart';
import 'package:apple_liquid_glass_example/motion/motion_page.dart';
import 'package:apple_liquid_glass_example/scenes/lens_page.dart';
import 'package:apple_liquid_glass_example/scenes/pads_page.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/gallery.dart';

// The most widgets a page builds again in a frame while a finger moves one of
// its sliders: a slider alone builds some 35.
const _mostRebuilt = 200;

Future<void> _rests(
  WidgetTester tester,
  String name, {
  int framesPerSecond = 0,
}) => _naming(
  name,
  () => tester.expectFramesRest(
    framesPerSecond: framesPerSecond,
    watch: const Duration(seconds: 1),
  ),
);

Future<void> _naming(String name, Future<void> Function() check) async {
  try {
    await check();
  } on TestFailure catch (failure) {
    fail('$name: ${failure.message}');
  }
}

// Moves a finger on every slider of [page] that is on, a few points a frame.
Future<void> _slides(WidgetTester tester, String name, Finder page) async {
  final sliders = find.descendant(
    of: page,
    matching: find.byType(GlassSlider),
  );
  for (final element in sliders.evaluate().toList()) {
    if (!element.mounted) continue;
    await Scrollable.ensureVisible(element, alignment: 0.5);
    await frames(tester, 10);
    final slider = find.byElementPredicate((at) => identical(at, element));
    final GlassSlider(:value, :min, :max, :onChanged) = tester.widget(slider);
    if (onChanged == null) continue;
    final at = (value - min) / (max - min);
    final track = tester.getRect(slider).deflate(14);
    final gesture = await tester.startGesture(
      Offset(track.left + track.width * at, track.center.dy),
    );
    await frames(tester, 20);
    final work = await tester.watchFrameWork(() async {
      for (var j = 0; j < 8; j++) {
        await gesture.moveBy(Offset(at > 0.5 ? -5 : 5, 0));
        await tester.pump(glassPumpStep);
      }
    });
    await gesture.up();
    await frames(tester, 20);
    expect(work.mostRebuilt, lessThan(_mostRebuilt), reason: '$name: $work');
  }
}

void main() {
  testWidgets('every component of the catalog comes to rest, and a finger on '
      'a slider of its page builds little of it', (tester) async {
    await launchGallery(tester);
    await _rests(tester, 'the catalog');
    for (final (_, _, title, _, _) in ComponentsPage.all) {
      await openComponent(tester, title);
      await _rests(
        tester,
        title,
        framesPerSecond: title == 'Activity indicator' ? 20 : 0,
      );
      await _slides(tester, title, componentPage);
      await closeComponent(tester);
    }
  });

  testWidgets('the Glass and Motion tabs come to rest wherever they are '
      'scrolled, the lens that moves by itself at once when it is out of '
      'view', (tester) async {
    await launchGallery(tester);
    for (final (tab, page) in const [
      ('Glass', GlassGalleryPage),
      ('Motion', MotionPage),
    ]) {
      await tester.tap(find.text(tab).last);
      await frames(tester);
      final position = tester
          .state<ScrollableState>(scrollOf(page).first)
          .position;
      for (var at = 600.0; ; at += 600) {
        position.jumpTo(at.clamp(0, position.maxScrollExtent));
        await frames(tester, 10);
        await _naming(
          '$tab at ${position.pixels.round()}',
          () => tester.expectFramesRest(
            watch: const Duration(seconds: 1),
            within: const Duration(seconds: 3),
          ),
        );
        if (at >= position.maxScrollExtent) break;
      }
      position.jumpTo(0);
      await frames(tester, 10);
      await _naming(
        '$tab at the top',
        () => tester.expectFramesRest(within: const Duration(seconds: 25)),
      );
      await _slides(tester, tab, find.byType(page));
    }
  });

  for (final (name, page) in const <(String, Widget)>[
    ('Lens', LensPage()),
    ('Pads', PadsPage()),
    ('Greenhouse', GreenhousePage()),
  ]) {
    testWidgets('$name comes to rest, and a finger on its slider builds '
        'little of it', (tester) async {
      await launchGallery(tester);
      Navigator.of(
        tester.element(find.byType(ComponentsPage)),
        rootNavigator: true,
      ).push(GlassPageRoute<void>(builder: (_) => page)).ignore();
      await frames(tester, 90);
      await _rests(tester, name);
      if (page is GreenhousePage) {
        await tester.tap(find.bySemanticsLabel(RegExp('^Light')).first);
        await frames(tester);
        await _rests(tester, "$name's light");
      }
      await _slides(tester, name, find.byWidget(page));
    });
  }
}
