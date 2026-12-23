import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart'
    show glassBarLayerHandles;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bar_items.dart';

Widget _app(List<String> labels) => MediaQuery(
  data: MediaQueryData(
    size: GlassTestWindows.iPhone.size,
    devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
    padding: GlassTestWindows.iPhone.padding,
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: GlassPageScaffold(
        toolbar: GlassToolbar(
          items: [
            for (final label in labels)
              GlassBarItem(
                key: ValueKey(label),
                label: Text(label),
                onPressed: () {},
              ),
          ],
        ),
        child: const SizedBox.expand(),
      ),
    ),
  ),
);

int _handles(WidgetTester tester) => tester.allRenderObjects
    .map(glassBarLayerHandles)
    .firstWhere((count) => count >= 0);

void main() {
  testWidgets('an item that left no longer holds a layer handle', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(['A', 'B', 'C']));
    await tester.pump(const Duration(seconds: 1));
    expect(_handles(tester), 3);
    for (var round = 0; round < 4; round++) {
      await tester.pumpWidget(_app(['A', 'N$round']));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      expect(_handles(tester), 2);
    }
  });

  // On a Pixel 6a a blurred item's own layer cost four passes, so a toolbar
  // whose items all changed drew at half the frame rate.
  testWidgets('items that come or go together fade and blur on one layer', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(['A', 'B', 'C']));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(_app(['A', 'D', 'E', 'F']));
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final blurred = [
      for (final layer in tester.layers.whereType<MotionTransitionLayer>())
        if (layer.blur > 0) layer,
    ];
    int items(ContainerLayer layer) {
      var count = 0;
      for (
        var child = layer.firstChild;
        child != null;
        child = child.nextSibling
      ) {
        count++;
      }
      return count;
    }

    expect([for (final layer in blurred) items(layer)]..sort(), [2, 3]);
  });

  testWidgets('items that blur alike but fade apart share one blur, the '
      'fainter fading on a layer inside it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      WidgetsApp(
        navigatorKey: navigator,
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(padding: const EdgeInsets.only(top: 62, bottom: 34)),
          child: GlassTestScope(child: child!),
        ),
        home: GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            automaticallyImplyLeading: false,
            leading: [barIcon('lone')],
            title: const Text('Home'),
            trailing: [barIcon('a'), barIcon('b'), barIcon('c')],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(
          builder: (_) => const GlassPageScaffold(
            navigationBar: GlassNavigationBar(title: Text('Next')),
            child: SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pump();
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    List<MotionTransitionLayer> kids(ContainerLayer layer) => [
      for (
        var child = layer.firstChild;
        child != null;
        child = child.nextSibling
      )
        if (child case final MotionTransitionLayer item) item,
    ];
    final blurred = [
      for (final layer in tester.layers.whereType<MotionTransitionLayer>())
        if (layer.blur > 0) layer,
    ];
    expect(blurred, hasLength(2), reason: 'the back button comes on its own');
    final leaving = blurred.singleWhere((layer) => kids(layer).length == 2);
    final faded = kids(leaving).singleWhere((layer) => layer.alpha != null);
    expect(faded.blur, 0);
    expect(kids(faded), hasLength(3));
  });
}
