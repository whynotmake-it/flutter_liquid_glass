import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _width = 240;
const _height = 160;

/// Where the offstage shape would be.
const _offstageSpot = (x: 180, y: 80);

void main() {
  final binding = SubmittedSceneBinding()
    ..captureWidth = _width
    ..captureHeight = _height;
  int differingBytes(RgbaImage a, RgbaImage b) {
    var count = 0;
    for (var i = 0; i < a.bytes.length; i++) {
      if ((a.bytes[i] - b.bytes[i]).abs() > 2) count++;
    }
    return count;
  }

  for (final fake in [false, true]) {
    for (final grouped in [false, true]) {
      final variant = '${fake ? 'fake' : 'real'} grouped=$grouped';

      Widget shape() => const RawGlass(
        shape: LiquidOval(),
        child: SizedBox.square(dimension: 80),
      );

      /// A layer with one onstage shape, unless [alone], and, unless [second]
      /// is null, a second shape whose [Offstage] follows [second], behind a
      /// [RepaintBoundary] of a fixed size so toggling it neither lays out
      /// nor repaints the layer.
      Widget scene(ValueNotifier<bool>? second, {bool alone = false}) {
        final children = Stack(
          children: [
            if (!alone) Positioned(left: 20, top: 40, child: shape()),
            if (second != null)
              Positioned(
                left: 140,
                top: 40,
                child: SizedBox.square(
                  dimension: 80,
                  child: RepaintBoundary(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: second,
                      builder: (_, offstage, child) =>
                          Offstage(offstage: offstage, child: child),
                      child: shape(),
                    ),
                  ),
                ),
              ),
          ],
        );
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: Colors.white)),
              const Positioned.fill(child: GridPaper(color: Colors.black)),
              RawGlassLayer(
                fake: fake,
                settings: const GlassOptics(
                  blur: 8,
                ),
                defaultAppearance: const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  tint: Color(0x80FF0000),
                ),
                child: grouped
                    ? LiquidGlassBlendGroup(child: children)
                    : children,
              ),
            ],
          ),
        );
      }

      testWidgets('an offstage shape in a layer is not rendered: $variant', (
        tester,
      ) async {
        useView(tester, Size(_width.toDouble(), _height.toDouble()));
        final offstage = ValueNotifier(true);
        addTearDown(offstage.dispose);

        await tester.pumpWidget(scene(null));
        await tester.pumpAndSettle();
        final without = await binding.nextFramePixels(tester);

        await tester.pumpWidget(scene(offstage));
        await tester.pumpAndSettle();
        expect(
          differingBytes(without, await binding.nextFramePixels(tester)),
          0,
          reason: 'the offstage shape draws nothing',
        );

        offstage.value = false;
        await tester.pumpAndSettle();
        final onstage = await binding.nextFramePixels(tester);
        expect(
          onstage.rgbaAt(_offstageSpot.x, _offstageSpot.y),
          isNot(without.rgbaAt(_offstageSpot.x, _offstageSpot.y)),
          reason: 'the shape draws once it is onstage',
        );

        offstage.value = true;
        await tester.pumpAndSettle();
        expect(
          differingBytes(without, await binding.nextFramePixels(tester)),
          0,
          reason: 'the shape draws nothing once offstage again',
        );
      });

      for (final alone in [false, true]) {
        testWidgets('a shape turning onstage and offstage under its own '
            'boundary shows in that frame: $variant alone=$alone', (
          tester,
        ) async {
          useView(tester, Size(_width.toDouble(), _height.toDouble()));
          final offstage = ValueNotifier(true);
          addTearDown(offstage.dispose);

          await tester.pumpWidget(scene(offstage, alone: alone));
          await tester.pumpAndSettle();
          final without = await binding.nextFramePixels(tester);

          GlassWork.lateMarks = 0;
          offstage.value = false;
          // One frame: the capture's pump is the one the change lands in.
          final onstage = await binding.nextFramePixels(tester);
          expect(
            onstage.rgbaAt(_offstageSpot.x, _offstageSpot.y),
            isNot(without.rgbaAt(_offstageSpot.x, _offstageSpot.y)),
            reason: 'the shape draws in the frame it comes onstage',
          );
          expect(
            GlassWork.lateMarks,
            0,
            reason: 'nothing is drawn a frame late',
          );

          offstage.value = true;
          expect(
            differingBytes(without, await binding.nextFramePixels(tester)),
            0,
            reason: 'the shape draws nothing from the frame it goes offstage',
          );
          expect(
            GlassWork.lateMarks,
            0,
            reason: 'nothing is drawn a frame late',
          );
        });
      }
    }
  }
}
