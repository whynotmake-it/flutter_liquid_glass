import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'submitted_scene_binding.dart';

final _effect = LiquidGlassFilterEffect.image(
  ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
  reach: 12,
);

Widget _filter({BackdropKey? key, bool grouped = false}) => SizedBox.square(
  dimension: 60,
  child: grouped
      ? LiquidGlassBackdropFilter.grouped(
          effect: _effect,
          child: const SizedBox.expand(),
        )
      : LiquidGlassBackdropFilter(
          effect: _effect,
          backdropGroupKey: key,
          child: const SizedBox.expand(),
        ),
);

// Two filters over a painted page, side by side or the second over the
// first, scaled by [scale] about their middle.
Widget _scene(
  Widget Function() filter, {
  bool overlap = false,
  double scale = 1,
  BackdropKey? group,
  Widget Function(Widget filter)? around,
}) {
  Widget each() => around?.call(filter()) ?? filter();
  final page = Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xFF3366AA)),
      Center(
        child: Transform.scale(
          scale: scale,
          child: SizedBox(
            width: 200,
            height: 100,
            child: Stack(
              children: [
                const Positioned(
                  left: 30,
                  top: 30,
                  width: 140,
                  height: 40,
                  child: ColoredBox(color: Color(0xFFEECC22)),
                ),
                Positioned(left: 10, top: 20, child: each()),
                Positioned(left: overlap ? 40 : 120, top: 20, child: each()),
              ],
            ),
          ),
        ),
      ),
    ],
  );
  return Directionality(
    textDirection: TextDirection.ltr,
    child: group == null
        ? page
        : BackdropGroup(backdropKey: group, child: page),
  );
}

void main() {
  final binding = SubmittedSceneBinding();

  Future<List<int?>> idsOf(WidgetTester tester, Widget scene) async {
    await tester.pumpWidget(scene);
    await tester.pump();
    return [...binding.backdropIds];
  }

  testWidgets('made with grouped under a BackdropGroup push one backdrop', (
    tester,
  ) async {
    final ids = await idsOf(
      tester,
      _scene(() => _filter(grouped: true), group: BackdropKey()),
    );
    expect(ids, [isNotNull, isNotNull]);
    expect(ids.first, ids.last);
  });

  testWidgets('given one backdropGroupKey push one backdrop', (
    tester,
  ) async {
    final key = BackdropKey();
    final ids = await idsOf(tester, _scene(() => _filter(key: key)));
    expect(ids, [isNotNull, isNotNull]);
    expect(ids.first, ids.last);
  });

  testWidgets('given neither read a backdrop each, under a BackdropGroup '
      'too', (tester) async {
    final ids = await idsOf(tester, _scene(_filter, group: BackdropKey()));
    expect(ids, [null, null]);
  });
}
