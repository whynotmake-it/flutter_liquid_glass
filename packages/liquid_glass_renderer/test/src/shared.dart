import 'dart:io' show File, Platform;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_shape.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/ground_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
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

/// An image's pixels, row by row, four bytes each: red, green, blue, alpha.
final class RgbaImage {
  RgbaImage(this.bytes, {required this.width, required this.height});

  final Uint8List bytes;
  final int width;
  final int height;

  /// The channels, 0 to 255, of the pixel in column [x] of row [y].
  ({int r, int g, int b, int a}) rgbaAt(int x, int y) {
    final at = (y * width + x) * 4;
    return (
      r: bytes[at],
      g: bytes[at + 1],
      b: bytes[at + 2],
      a: bytes[at + 3],
    );
  }
}

/// The pixels of [image], which stays the caller's to dispose.
Future<RgbaImage> rgbaImageOf(WidgetTester tester, ui.Image image) async {
  final data = (await tester.runAsync(image.toByteData))!;
  return RgbaImage(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    width: image.width,
    height: image.height,
  );
}

/// The pixels of the repaint boundary [boundary] finds, drawn at
/// [pixelRatio].
Future<RgbaImage> boundaryImage(
  WidgetTester tester,
  Finder boundary, {
  double pixelRatio = 1,
}) async {
  final render = tester.renderObject<RenderRepaintBoundary>(boundary);
  final image = (await tester.runAsync(
    () => render.toImage(pixelRatio: pixelRatio),
  ))!;
  final pixels = await rgbaImageOf(tester, image);
  image.dispose();
  return pixels;
}

/// Pumps [scene] and one frame more, then reads the physical pixels of the
/// whole view, which its root layer already draws in.
Future<RgbaImage> pumpViewImage(WidgetTester tester, Widget scene) async {
  await tester.pumpWidget(scene);
  await tester.pump();
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final image = (await tester.runAsync(
    () => layer.toImage(Offset.zero & tester.view.physicalSize),
  ))!;
  final pixels = await rgbaImageOf(tester, image);
  image.dispose();
  return pixels;
}

/// A view of [physicalSize] device pixels at [devicePixelRatio] that keeps
/// the image of every scene it is given.
final class CapturingView extends TestFlutterView {
  /// Creates the view over the tester's.
  CapturingView(
    WidgetTester tester, {
    required Size physicalSize,
    required double devicePixelRatio,
  }) : super(
         view: tester.view,
         platformDispatcher: tester.platformDispatcher,
         display: tester.view.display,
       ) {
    this.physicalSize = physicalSize;
    this.devicePixelRatio = devicePixelRatio;
  }

  /// The image of the last scene.
  ui.Image? last;

  @override
  void render(ui.Scene scene, {Size? size}) {
    last?.dispose();
    last = scene.toImageSync(
      physicalSize.width.toInt(),
      physicalSize.height.toInt(),
    );
  }

  /// The RGBA bytes of [last].
  Future<Uint8List> bytes(WidgetTester tester) async {
    final data = (await tester.runAsync(last!.toByteData))!;
    return data.buffer.asUint8List();
  }
}

/// The bytes of [boundaryImage].
Future<Uint8List> boundaryPixels(
  WidgetTester tester,
  Finder boundary, {
  double pixelRatio = 1,
}) async =>
    (await boundaryImage(tester, boundary, pixelRatio: pixelRatio)).bytes;

/// Sizes the test's view to [physicalSize] at [pixelRatio] until the test
/// ends.
void useView(WidgetTester tester, Size physicalSize, {double pixelRatio = 1}) {
  tester.view
    ..physicalSize = physicalSize
    ..devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);
}

/// The one glass layer of the scene; fails where there is none or several.
RenderLiquidGlassLayer glassLayerOf(WidgetTester tester) {
  final layers = tester.allRenderObjects
      .whereType<RenderLiquidGlassLayer>()
      .toSet();
  expect(layers, hasLength(1), reason: 'the scene holds one glass layer');
  return layers.single;
}

/// The [GlassFrames] of every view.
List<GlassFrames> glassFrames() =>
    GlassFrames.debugAllUnder(RendererBinding.instance.rootPipelineOwner);

/// One 120 x 60 regular glass, a superellipse of radius 20.
const regularGlass = RawGlassLayer(
  settings: GlassOptics.ios27Regular(),
  child: SizedBox(
    width: 120,
    height: 60,
    child: RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 20),
      child: SizedBox.expand(),
    ),
  ),
);

/// A regular glass button of 80 x 40 at [left], [top] of a [Stack], a
/// superellipse of radius 20.
Widget glassButton(double left, double top) => Positioned(
  left: left,
  top: top,
  width: 80,
  height: 40,
  child: const RawGlassLayer(
    settings: GlassOptics.ios27Regular(),
    child: RawGlass(
      shape: LiquidRoundedSuperellipse(radius: 20),
      child: SizedBox.expand(),
    ),
  ),
);

/// [rgba], channels 0 to 255, through the 5 x 4 [matrix] of
/// `ColorFilter.matrix`, whose fifth column adds 0 to 255; unclamped.
List<double> throughColorMatrix(List<double> matrix, List<num> rgba) => [
  for (var row = 0; row < 4; row++)
    matrix[row * 5] * rgba[0] +
        matrix[row * 5 + 1] * rgba[1] +
        matrix[row * 5 + 2] * rgba[2] +
        matrix[row * 5 + 3] * rgba[3] +
        matrix[row * 5 + 4],
];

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

/// The page the underlay tests put glass over: a mirrored gradient that
/// [shift] moves, under a line of white text.
Widget underlayPage({double shift = 0}) => DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(
      colors: const [Color(0xFF1E3A8A), Color(0xFFF59E0B), Color(0xFF10B981)],
      begin: Alignment(-1 + shift, -1),
      end: Alignment.bottomRight,
      tileMode: TileMode.mirror,
    ),
  ),
  child: const Center(
    child: Text(
      'Page under the glass',
      style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 22),
    ),
  ),
);

/// Draws every copy of the current test into an image, as copies asked for
/// with a filter always are, for tests of how images are shared and held.
void copyIntoImages() {
  debugGlassPolicy = const PlanPolicy(maxPasses: 0);
}

/// A box filled with [color] that says so to the glass on it.
class const OpaqueGround({required final Color color, super.child, super.key})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGround(color);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderGround).color = color;
}

class _RenderGround(Color color) extends RenderProxyBox {
  Color get color => _color;
  Color _color = color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.addLayer(LiquidGlassGroundLayer(offset & size, color: _color));
    super.paint(context, offset);
  }
}
