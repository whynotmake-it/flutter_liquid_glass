import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';
import 'package:liquid_glass_renderer/src/rendering/rounded_superellipse_parameters.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';

import 'gpu_test_helpers.dart';
import 'shared.dart';

// Exactness of the geometry atlas, which evaluates only the tiles near an
// edge and holds constants for the rest.
//
// Renders a spread of sheets, pills, ovals and blend groups and checks the
// atlas through its table: rules any correct geometry follows, and a circle
// against its exact distance.
class _Shape {
  const _Shape(
    this.type,
    this.w,
    this.h,
    this.r,
    this.cx,
    this.cy, {
    this.scale = 1,
    this.basis = (1, 0, 0, 1),
  });
  final RawShapeType type;
  final double w;
  final double h;
  final double r;
  final double cx;
  final double cy;
  final double scale;
  final (double, double, double, double) basis;
}

class _Scene {
  const _Scene(
    this.name,
    this.width,
    this.height,
    this.shapes, {
    this.blend = 0,
    this.refractionHeight = 24,
    this.refractionAmount = 72,
    this.fits = true,
    this.contourExtent = 0.5,
    this.offsetX = 0,
    this.offsetY = 0,
  });
  final String name;
  final int width;
  final int height;
  final List<_Shape> shapes;
  final double blend;
  final double refractionHeight;
  final double refractionAmount;
  final double contourExtent;
  final bool fits;
  final double offsetX;
  final double offsetY;
}

final _scenes = <_Scene>[
  for (final (w, h, r) in [
    (390.0, 600.0, 40.0),
    (1170.0, 1500.0, 120.0),
    (720.0, 300.0, 96.0),
    (96.0, 96.0, 48.0),
    (360.0, 150.0, 75.0),
    (200.0, 64.0, 32.0),
    (201.0, 63.0, 20.0),
  ])
    for (final (rh, ra, fits) in [
      (24.0, 72.0, true),
      (60.0, 180.0, true),
      (60.0, 180.0, false),
      (9.0, 27.0, false),
    ])
      _Scene(
        'sheet_${w.toInt()}x${h.toInt()}_r${r.toInt()}_h${rh.toInt()}$fits',
        w.toInt() + 40,
        h.toInt() + 40,
        [
          _Shape(
            RawShapeType.squircle,
            w,
            h,
            r,
            (w + 40) / 2 + 0.3,
            (h + 40) / 2 - 0.2,
          ),
        ],
        refractionHeight: rh,
        refractionAmount: ra,
        fits: fits,
        contourExtent: 6,
      ),
  const _Scene('rrect_sheet', 500, 400, [
    _Shape(RawShapeType.roundedRectangle, 450, 350, 40, 250, 200),
  ], contourExtent: 6),
  const _Scene('oval_wide', 600, 300, [
    _Shape(RawShapeType.ellipse, 560, 260, 0, 300, 150),
  ], contourExtent: 6),
  const _Scene(
    'circle',
    300,
    300,
    [_Shape(RawShapeType.ellipse, 260, 260, 0, 150, 150)],
    refractionHeight: 60,
    refractionAmount: 180,
  ),
  const _Scene('stretched_sheet', 520, 420, [
    _Shape(
      RawShapeType.squircle,
      300,
      200,
      50,
      260,
      210,
      scale: 1.2,
      basis: (0.8, 0.1, -0.1, 0.9),
    ),
  ], contourExtent: 6),
  _Scene(
    'blend5_pills',
    900,
    300,
    [
      for (var i = 0; i < 5; i++)
        _Shape(
          RawShapeType.squircle,
          150,
          120,
          60,
          100.0 + i * 175 + (i.isOdd ? 6 : 0),
          150,
        ),
    ],
    blend: 36,
    refractionHeight: 40,
    refractionAmount: 120,
    contourExtent: 6,
  ),
  const _Scene('small_pill_in_large_texture', 1000, 1000, [
    _Shape(RawShapeType.squircle, 150, 60, 30, 400.5, 250.25),
  ], contourExtent: 6),
  const _Scene(
    'offset_pill',
    900,
    700,
    [_Shape(RawShapeType.squircle, 200, 80, 40, 600.5, 500.25)],
    contourExtent: 6,
    offsetX: 137,
    offsetY: 61,
  ),
  const _Scene(
    'far_apart_groups',
    1300,
    1000,
    [
      _Shape(RawShapeType.squircle, 200, 70, 35, 140, 100),
      _Shape(RawShapeType.squircle, 160, 70, 35, 290, 110),
      _Shape(RawShapeType.squircle, 220, 90, 45, 1100, 880),
      _Shape(RawShapeType.ellipse, 90, 90, 0, 1180, 760),
    ],
    blend: 30,
    refractionHeight: 40,
    refractionAmount: 120,
    contourExtent: 6,
  ),
  const _Scene('far_apart_sheets', 1200, 1200, [
    _Shape(RawShapeType.squircle, 380, 300, 50, 230, 190),
    _Shape(RawShapeType.squircle, 300, 260, 60, 950, 980),
  ], contourExtent: 6),
  const _Scene(
    'blend_overlap_sheets',
    800,
    700,
    [
      _Shape(RawShapeType.squircle, 600, 420, 80, 330, 250),
      _Shape(RawShapeType.squircle, 360, 240, 60, 480, 470),
      _Shape(RawShapeType.ellipse, 200, 200, 0, 140, 540),
    ],
    blend: 60,
    refractionHeight: 60,
    refractionAmount: 180,
    contourExtent: 6,
  ),
];

Future<AtlasTexels> _renderAtlas(
  FlutterGpuGeometryRenderer renderer,
  _Scene scene,
) async {
  final shapeData = <double>[];
  final rseData = <double>[];
  final bounds = <double>[];
  for (var i = 0; i < scene.shapes.length; i++) {
    final s = scene.shapes[i];
    final cx = s.cx - scene.offsetX;
    final cy = s.cy - scene.offsetY;
    shapeData.addAll(
      ShapeSet.row(
        type: s.type,
        width: s.w,
        height: s.h,
        radius: s.r,
        center: ui.Offset(cx, cy),
        inverse: s.basis,
        distanceScale: s.scale,
        blend: scene.blend,
        startsGroup: i == 0,
      ),
    );
    rseData.addAll(
      s.type == RawShapeType.squircle
          ? roundedSuperellipseParameters(ui.Size(s.w, s.h), s.r).floats
          : List<double>.filled(12, 0),
    );
    final hw = s.w * s.scale;
    final hh = s.h * s.scale;
    bounds.addAll([cx - hw, cy - hh, cx + hw, cy + hh]);
  }
  final image = renderer
      .renderAtlas(
        Tiling.shapes(
          ShapeSet.rows(
            shapes: shapeData,
            boxes: bounds,
            superellipses: rseData,
          ),
          width: scene.width,
          height: scene.height,
          reach: _reachOf(scene),
        ),
      )
      .image;
  return AtlasTexels.read(image);
}

GlassReach _reachOf(_Scene scene) => GlassReach(
  inward: scene.refractionHeight + 1,
  outward: scene.contourExtent + 1,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the atlas is finite everywhere and positive inside every shape',
    () async {
      final renderer = await createGeometryRenderer();
      for (final scene in _scenes) {
        final atlas = await _renderAtlas(renderer, scene);
        var inside = 0;
        for (var y = 0; y < scene.height; y++) {
          for (var x = 0; x < scene.width; x++) {
            final inward = atlas.inwardAt(x, y);
            expect(inward.isFinite, isTrue, reason: '${scene.name} $x, $y');
            if (inward > 0) inside++;
          }
        }
        expect(inside, greaterThan(0), reason: scene.name);
      }
    },
    skip: expectFlutterGpuFallback,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test("a circle's atlas holds its exact distance near the edge", () async {
    final renderer = await createGeometryRenderer();
    final scene = _scenes.firstWhere((scene) => scene.name == 'circle');
    final atlas = await _renderAtlas(renderer, scene);
    final reach = _reachOf(scene);
    const radius = 130.0;
    const center = 150.0;
    var checked = 0;
    var worst = 0.0;
    for (var y = 0; y < scene.height; y++) {
      for (var x = 0; x < scene.width; x++) {
        final dx = x + 0.5 - center;
        final dy = y + 0.5 - center;
        final inward = radius - math.sqrt(dx * dx + dy * dy);
        if (inward < -reach.outward || inward > 12) continue;
        worst = math.max(worst, (atlas.inwardAt(x, y) - inward).abs());
        checked++;
      }
    }
    expect(checked, greaterThan(10000));
    expect(worst, lessThan(0.05));
  }, skip: expectFlutterGpuFallback);

  test('glass that reads its depth to the middle holds it past the reach: '
      'within half an interior texel of the exact depth, with half its '
      'shorter side', () async {
    final renderer = await createGeometryRenderer();
    const width = 960;
    const height = 1140;
    const w = 900.0;
    const h = 1080.0;
    const r = 120.0;
    const cx = width / 2;
    const cy = height / 2;
    final tiling = Tiling.shapes(
      ShapeSet.rows(
        shapes: ShapeSet.row(
          type: RawShapeType.roundedRectangle,
          width: w,
          height: h,
          radius: r,
          center: const ui.Offset(cx, cy),
        ),
        boxes: const [cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2],
      ),
      width: width,
      height: height,
      reach: const GlassReach(
        inward: 64,
        outward: 2,
        coarseTexel: 4,
        interiorTexel: Tiling.size,
      ),
    );
    expect(tiling.deeps, isEmpty);
    final atlas = await AtlasTexels.read(renderer.renderAtlas(tiling).image);
    var checked = 0;
    var worst = 0.0;
    for (var y = 0; y < height; y += 3) {
      for (var x = 0; x < width; x += 3) {
        final inward = -roundedBoxDistance(
          Offset(x + 0.5 - cx, y + 0.5 - cy),
          const Size(w, h),
          r,
        );
        if (inward < 66) continue;
        final (depth, _, _, half) = atlas.pixel(x, y);
        worst = math.max(worst, (depth - inward).abs());
        expect(half, closeTo(w / 2, 0.5), reason: '$x, $y');
        checked++;
      }
    }
    expect(checked, greaterThan(50000));
    expect(worst, lessThanOrEqualTo(Tiling.size / 2));
  }, skip: expectFlutterGpuFallback);
}
