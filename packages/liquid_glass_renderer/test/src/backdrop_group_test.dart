import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/rig_fill.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_rig.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

void main() {
  group('glass reading its backdrop directly', () {
    setUp(() {
      debugLiquidGlassReadsCopies = false;
    });

    Widget glass() => const RawGlassLayer(
      child: RawGlass(
        shape: LiquidOval(),
        child: SizedBox.square(dimension: 80),
      ),
    );

    BackdropKey? keyOf(WidgetTester tester) =>
        glassLayerOf(tester).debugBackdropFilterLayer!.backdropKey;

    testWidgets('shares the backdrop of the nearest BackdropGroup', (
      tester,
    ) async {
      final first = BackdropKey();
      await tester.pumpWidget(
        CupertinoApp(
          home: BackdropGroup(backdropKey: first, child: glass()),
        ),
      );
      await tester.pumpAndSettle();
      expect(keyOf(tester), same(first));

      final second = BackdropKey();
      await tester.pumpWidget(
        CupertinoApp(
          home: BackdropGroup(backdropKey: second, child: glass()),
        ),
      );
      await tester.pump();
      expect(keyOf(tester), same(second));
    });

    testWidgets('reads a backdrop of its own outside a BackdropGroup', (
      tester,
    ) async {
      await tester.pumpWidget(
        CupertinoApp(home: Column(children: [glass(), glass()])),
      );
      await tester.pumpAndSettle();
      final keys = tester.allRenderObjects
          .whereType<RenderLiquidGlassLayer>()
          .map((glass) => glass.debugBackdropFilterLayer!.backdropKey)
          .toList();
      expect(keys, everyElement(isNotNull));
      expect(keys.first, isNot(same(keys.last)));
    });
  });

  group('a LiquidGlassBackdropFilter reading its backdrop directly', () {
    setUp(() {
      debugLiquidGlassReadsCopies = false;
    });

    final effect = LiquidGlassFilterEffect.image(
      ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      reach: 12,
    );

    Future<List<BackdropKey?>> keysOf(
      WidgetTester tester,
      Widget Function() filter, {
      BackdropKey? group,
    }) async {
      final filters = Column(
        children: [
          SizedBox.square(dimension: 80, child: filter()),
          SizedBox.square(dimension: 80, child: filter()),
        ],
      );
      await tester.pumpWidget(
        CupertinoApp(
          home: group == null
              ? filters
              : BackdropGroup(backdropKey: group, child: filters),
        ),
      );
      await tester.pumpAndSettle();
      return [
        for (final layer
            in tester.layers.whereType<LiquidGlassBackdropFilterLayer>())
          layer.backdropKey,
      ];
    }

    testWidgets('made with grouped shares the backdrop of the nearest '
        'BackdropGroup', (tester) async {
      final group = BackdropKey();
      final keys = await keysOf(
        tester,
        () => LiquidGlassBackdropFilter.grouped(
          effect: effect,
          child: const SizedBox.expand(),
        ),
        group: group,
      );
      expect(keys, [same(group), same(group)]);
    });

    testWidgets('given a backdropGroupKey shares that backdrop', (
      tester,
    ) async {
      final key = BackdropKey();
      final keys = await keysOf(
        tester,
        () => LiquidGlassBackdropFilter(
          effect: effect,
          backdropGroupKey: key,
          child: const SizedBox.expand(),
        ),
      );
      expect(keys, [same(key), same(key)]);
    });

    testWidgets('reads a backdrop of its own otherwise, under a '
        'BackdropGroup too', (tester) async {
      final keys = await keysOf(
        tester,
        () => LiquidGlassBackdropFilter(
          effect: effect,
          child: const SizedBox.expand(),
        ),
        group: BackdropKey(),
      );
      expect(keys, [isNull, isNull]);
    });
  });

  test("a planned read keeps the backdrop the plan gave it", () {
    final rig = BackdropRig();
    final filter = ui.ImageFilter.blur(sigmaX: 1, sigmaY: 1);
    final planned = BackdropKey();
    rig.bindFilter(filter);
    RigFill(rig).showBackdrop(planned, work: const {});
    rig.bindFilter(filter);
    expect(rig.filterLayer!.backdropKey, same(planned));

    final group = BackdropKey();
    rig
      ..bindFilter(filter)
      ..shareBackdrop(group);
    expect(rig.filterLayer!.backdropKey, same(group));
  });
}
