// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass draws
// over its copy only where shader filters are supported.
@Tags(['composer'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

Widget _glass({
  required Offset at,
  required Key key,
}) => Positioned(
  key: key,
  left: at.dx,
  top: at.dy,
  width: 160,
  height: 80,
  child: const RawGlassLayer(
    settings: GlassOptics.ios27Regular(),
    child: RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 24),
      child: SizedBox.expand(),
    ),
  ),
);

const _still = Key('still');

Widget _scene(double moving) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const ColoredBox(color: Color(0xFF204060), child: SizedBox.expand()),
      _glass(at: const Offset(20, 40), key: _still),
      _glass(at: Offset(600 - moving, 480), key: const Key('moving')),
    ],
  ),
);

RenderLiquidGlassLayer _stillLayer(WidgetTester tester) => tester
    .renderObjectList<RenderLiquidGlassLayer>(
      find.descendant(
        of: find.byKey(_still),
        matching: find.byElementPredicate(
          (element) => element.renderObject is RenderLiquidGlassLayer,
        ),
      ),
    )
    .first;

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  testWidgets('glass at rest beside glass that moves reads the lanes it read '
      'before, though each plan lays its copy out anew', (tester) async {
    ReadLayout? layout;
    List<double>? lanes;
    var relaid = 0;
    for (var step = 0; step < 8; step++) {
      await tester.pumpWidget(_scene(step * 7));
      final layer = _stillLayer(tester);
      final read = (layer.debugFate! as LeadFate).read;
      if (read.source is! SceneRead) continue;
      expect(CornerPlace.inFrame(read.layout).levels, isNotNull);
      final now = layer.debugReadDraw!.reading.copy;
      if (layout != null && !identical(read.layout, layout)) {
        relaid++;
        expect(now, same(lanes), reason: 'step $step');
      }
      layout = read.layout;
      lanes = now;
    }
    expect(relaid, greaterThan(3));
    expect(tester.takeException(), isNull);
  }, skip: skipProperGlassTests);
}
