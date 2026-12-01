import 'dart:io' show File, Platform;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:material_ui/material_ui.dart';

const expectFlutterGpuFallback = bool.fromEnvironment(
  'EXPECT_FLUTTER_GPU_FALLBACK',
);

bool get skipProperGlassTests =>
    expectFlutterGpuFallback || !ui.ImageFilter.isShaderFilterSupported;

/// Alchemist still calls `testWidgets` when a golden is tagged `golden`, and
/// Flutter 3.44 asserts that the variant is non-empty. Platform goldens are
/// macOS-only, so skip registration on other hosts instead of loading an
/// empty variant.
bool get skipGoldenTests => skipProperGlassTests || !Platform.isMacOS;

void expectGeneratedFile(String path, String text) {
  final file = File(path);
  if (const bool.fromEnvironment('UPDATE_SHADER_CONSTANTS')) {
    file.writeAsStringSync(text);
    return;
  }
  expect(
    file.readAsStringSync(),
    text,
    reason:
        '$path is generated: run with '
        '--dart-define=UPDATE_SHADER_CONSTANTS=true.',
  );
}

/// Compares [actual] with the pixel reference at [path], on macOS only.
///
/// References are rendered by `flutter test --update-goldens` on the macOS
/// image the CI golden job uses; flutter_tester rasterizes differently on
/// other hosts, so they skip the comparison and keep the test's other checks.
Future<void> expectMacOSGolden(Object? actual, String path) async {
  if (!Platform.isMacOS) return;
  await expectLater(actual, matchesGoldenFile(path));
}

/// The pixels of the repaint boundary [boundary] finds, drawn at
/// [pixelRatio].
Future<Uint8List> boundaryPixels(
  WidgetTester tester,
  Finder boundary, {
  double pixelRatio = 1,
}) async {
  final render = tester.renderObject<RenderRepaintBoundary>(boundary);
  final image = (await tester.runAsync(
    () => render.toImage(pixelRatio: pixelRatio),
  ))!;
  final bytes = (await tester.runAsync(image.toByteData))!;
  image.dispose();
  return bytes.buffer.asUint8List();
}

/// The largest channel difference between two frames.
int largestDifference(List<int> a, List<int> b) {
  var largest = 0;
  for (var i = 0; i < a.length; i++) {
    final d = (a[i] - b[i]).abs();
    if (d > largest) largest = d;
  }
  return largest;
}

/// The most a channel may differ between unclipped glass that holds no other
/// glass over a held image of its copy and the same glass over the copy
/// drawn in the frame: the two routes round apart, by one level in one
/// channel of one pixel where the copy holds two device pixels a side
/// (visibility_frame_test on macOS). A clip, a frost or glass held in the
/// copy parts them further, by the bounds their own tests hold.
const heldImageDrift = 1;

/// [heldImageDrift] where the glass draws an iOS 27 dark specular: its ring
/// darkens what each route holds under it, two levels apart over the edge
/// of a glyph (in_frame_copy_test).
const heldImageRingDrift = 2;

final testScenarioConstraints = BoxConstraints.tight(const Size(500, 500));

const settingsWithoutLighting = GlassOptics(blur: 0);

const unlitDirect = GlassColorModel.direct(
  brightness: Brightness.light,
  glintStrength: 0,
  contourStrength: 0,
  bevelShadowStrength: 0,
);

const appearanceWithoutLighting = GlassAppearance(
  colorModel: unlitDirect,
);

Matrix4 stretchedBy(Offset pull, Size size) {
  final relX = pull.dx.abs() / size.width;
  final relY = pull.dy.abs() / size.height;
  final baseX = 1 + relX;
  final baseY = 1 + relY;
  final areaGrowth = 1 + math.sqrt(relX * relX + relY * relY) * 0.5;
  final correction = math.sqrt(areaGrowth / (baseX * baseY));
  final move = pull * 1.5;
  return Matrix4.translationValues(move.dx, move.dy, 0)
    ..scaleByDouble(baseX * correction, baseY * correction, 1, 1);
}

Widget buildWithGridPaper(Widget child) {
  return ColoredBox(
    color: Colors.white,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          const Positioned.fill(
            child: GridPaper(
              color: Colors.black,
            ),
          ),
          Center(
            child: child,
          ),
        ],
      ),
    ),
  );
}

/// Draws every copy of the current test into an image, as copies asked for
/// with a filter always are, for tests of how images are shared and held.
void copyIntoImages() {
  debugGlassPolicy = const PlanPolicy(maxPasses: 0);
}
