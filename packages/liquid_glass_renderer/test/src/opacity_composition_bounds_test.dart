import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  runOpacityCompositionBoundsTests(SubmittedSceneBinding());
}

/// Shared host/device workload; the device binding must capture submitted
/// scenes (see [SubmittedSceneCapture]).
void runOpacityCompositionBoundsTests(TestWidgetsFlutterBinding testBinding) {
  final binding = (testBinding as SubmittedSceneCapture)
    ..captureWidth = 240
    ..captureHeight = 160;
  for (final fake in [true, false]) {
    testWidgets(
      'composition preserves foreground bounds and motion fake=$fake',
      (
        tester,
      ) async {
        useView(tester, const Size(240, 160));
        await tester.runAsync(
          () => GlassShaderPrograms.precacheShaders([
            ShaderProgram.fakeGlassSurface.key,
          ]),
        );
        final movement = ValueNotifier(Offset.zero);
        addTearDown(movement.dispose);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: ColoredBox(
              color: Colors.white,
              child: RawGlassLayer(
                fake: fake,
                child: Stack(
                  children: [
                    Positioned(
                      left: 35,
                      top: 40,
                      child: ValueListenableBuilder<Offset>(
                        valueListenable: movement,
                        child: const RawGlass(
                          shape: LiquidOval(),
                          child: SizedBox.square(
                            dimension: 80,
                            child: Center(
                              child: SizedBox.square(
                                dimension: 10,
                                child: ColoredBox(color: Colors.red),
                              ),
                            ),
                          ),
                        ),
                        builder: (_, value, child) => Transform.translate(
                          offset: value,
                          child: child,
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 190,
                      top: 70,
                      child: SizedBox.square(
                        dimension: 20,
                        child: ColoredBox(color: Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.pump();
        final before = await binding.nextFramePixels(tester);
        movement.value = const Offset(20, 0);
        final moved = await binding.nextFramePixels(tester);
        const blue = (r: 33, g: 150, b: 243, a: 255);
        const red = (r: 244, g: 67, b: 54, a: 255);
        expect(
          [
            before.rgbaAt(200, 80),
            moved.rgbaAt(200, 80),
            before.rgbaAt(75, 80),
            moved.rgbaAt(95, 80),
          ],
          [blue, blue, red, red],
          reason:
              'Backdrop clips must not clip unrelated foreground, and '
              'retained motion must move a glass child exactly once.',
        );
      },
      skip: !fake && skipProperGlassTests,
    );
  }
}
