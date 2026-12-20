// A selector keeps the layers its lens pushes between paints: frames of a
// lens pressed, then dragged to and fro, on a tab bar or a segmented control
// make no clip, opacity, transform or filter layer, on the liquid renderer,
// where a lifted lens bends its copies off the view's tree, and on flat
// glass, where they draw in it.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart'
    show debugLiquidGlassReadsCopies;

import 'conformance/harness.dart';
import 'conformance/registry.dart';

bool _pushedBySelectors(Layer layer) =>
    layer is ClipRectLayer ||
    layer is ClipPathLayer ||
    layer is ClipRSuperellipseLayer ||
    layer is OpacityLayer ||
    layer is TransformLayer ||
    layer is ImageFilterLayer;

// The layers of the kinds a selector pushes made in each of [frames] frames
// [frame] pumps, in the view's tree or off it.
Future<List<List<String>>> _madeLayers(
  WidgetTester tester, {
  required int frames,
  required Future<void> Function(int frame) frame,
}) async {
  final made = <String>[];
  void heard(ObjectEvent event) {
    if (event
        case ObjectCreated(
          object: final Layer layer,
        )
        when _pushedBySelectors(layer)) {
      made.add('${layer.runtimeType}');
    }
  }

  FlutterMemoryAllocations.instance.addListener(heard);
  try {
    final perFrame = <List<String>>[];
    for (var i = 0; i < frames; i++) {
      made.clear();
      await frame(i);
      perFrame.add(List.of(made));
    }
    return perFrame;
  } finally {
    FlutterMemoryAllocations.instance.removeListener(heard);
  }
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  for (final (name, renderer) in <(String, GlassRenderer)>[
    ('the liquid renderer', const LiquidGlassRenderer()),
    ('flat glass', const FlatGlassRenderer()),
  ]) {
    for (final id in ['GlassTabBar', 'GlassSegmentedControl']) {
      testWidgets('frames of a lens pressed and dragged to and fro on a $id '
          'on $name make no layer', (tester) async {
        final entry = registry.firstWhere((entry) => entry.id == id);
        await pumpEntry(tester, entry, renderer: renderer);
        final at = tester.getRect(entry.part ?? subject);
        final hand = await tester.startGesture(
          at.centerLeft + const Offset(40, 0),
        );
        // The first frames of the press make the layers of the slots the
        // lens reaches and of its copies as they appear.
        await tester.pumpMotionFrames(8);
        final pressed = await _madeLayers(
          tester,
          frames: 12,
          frame: (_) => tester.pump(glassPumpStep),
        );
        await hand.moveBy(const Offset(12, 0));
        await tester.pumpMotionFrames(10);
        final dragged = await _madeLayers(
          tester,
          frames: 30,
          frame: (i) async {
            await hand.moveBy(Offset(i.isEven ? -6 : 6, 0));
            await tester.pump(glassPumpStep);
          },
        );
        await hand.up();
        await tester.pumpMotionFrames(90);
        expect(pressed, everyElement(isEmpty), reason: 'pressed');
        expect(dragged, everyElement(isEmpty), reason: 'dragged');
      });
    }
  }
}
