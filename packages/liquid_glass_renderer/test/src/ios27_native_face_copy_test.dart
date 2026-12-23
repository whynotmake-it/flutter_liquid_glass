import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:material_ui/material_ui.dart';

import 'ios27/ios27_native_faces.dart';
import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  runNativeFaceCopyTests(SubmittedSceneBinding());
}

/// Shared host/device workload: the native face table of
/// ios27_native_face_test.dart over glass that reads what lies under it,
/// which a device reads from a copy of the frame. flutter_tester reads a
/// backdrop filter, which it draws only in its first render, so the host
/// skips it.
void runNativeFaceCopyTests(TestWidgetsFlutterBinding testBinding) {
  final binding = (testBinding as SubmittedSceneCapture)
    ..captureWidth = nativeFaceView.width.toInt()
    ..captureHeight = nativeFaceView.height.toInt();
  testWidgets(
    'glass reading a copy over a plain color shows the face native glass '
    'of its size shows',
    (tester) async {
      await tester.runAsync(precacheLiquidGlass);
      useView(tester, nativeFaceView);
      final off = <String>[];
      final misses = <int>[];
      final atTwo = <String>[];
      for (final face in nativeFaceCases) {
        final (brightness, size, slider, page, native, tint) = face;
        await tester.pumpWidget(
          nativeFaceScene(
            brightness,
            size,
            slider,
            page,
            tint: tint,
            solid: false,
          ),
        );
        await tester.pump();
        final frame = await binding.nextFramePixels(tester);
        final (:r, :g, :b, a: _) = frame.rgbaAt(
          frame.width ~/ 2,
          frame.height ~/ 2,
        );
        final drawn = [r, g, b];
        final miss = nativeFaceMiss(drawn, native);
        misses.add(miss);
        final line = nativeFaceReport(face, drawn);
        if (miss == 2) atTwo.add(line);
        if (miss > nativeFaceTolerance) {
          off.add(line);
        }
        await tester.pumpWidget(const SizedBox());
      }
      debugPrint(
        'copy path face: ${misses.length} cases, '
        '${misses.where((m) => m <= 1).length} within 1, '
        '${misses.where((m) => m == 2).length} at 2, '
        'worst ${misses.reduce((a, b) => a > b ? a : b)}\n'
        '${atTwo.join('\n')}',
      );
      expect(off, isEmpty, reason: off.join('\n'));
    },
    skip: binding.isFlutterTester,
  );
}
