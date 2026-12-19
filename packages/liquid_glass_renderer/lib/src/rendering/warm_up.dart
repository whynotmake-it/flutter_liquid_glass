import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/bent_content.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_color.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_field_image.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/paint_fake_glass_surface.dart';
import 'package:liquid_glass_renderer/src/rendering/recording_shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_filter.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';

/// What the last completed [warmLiquidGlassPipelines] drew, or null before
/// one completed: the backdrop filters of one row, the copy reads, the
/// shadows under them, and the asset keys of the programs it drew.
@visibleForTesting
({int filters, int copies, int shadows, Set<String> programs})?
debugWarmUpDraws;

/// A layer of the warm-up's first row, drawn in the cell it is given.
@internal
typedef CopyWarmUpLayer = Layer Function(Rect cell);

/// What a planner that draws glass over copies adds to the warm-up, given
/// the final shaders as backdrop filters ([finals]), the shapes' atlas, the
/// size of a copy in a cell, and the list of what the warm-up disposes when
/// it is done: backdrop filters every row draws, shaders the first row
/// paints, the programs they draw, and layers of the first row.
@internal
typedef CopyWarmUp =
    ({
      List<ui.ImageFilter> filters,
      List<ui.FragmentShader> solids,
      Set<String> programs,
      List<CopyWarmUpLayer> firstRow,
    })
    Function({
      required List<ui.ImageFilter> finals,
      required ui.Image atlas,
      required Size copySize,
      required List<VoidCallback> owned,
    });

/// The longest the warm-up waits for its scene on the raster thread.
const Duration _sceneTimeout = Duration(seconds: 2);

/// The side of one warm-up cell, in logical pixels.
const double _cell = 24;

/// What a cell draws in, inside its margin.
const Size _copySize = Size(_cell - 4, _cell - 4);

/// Frost sigmas, in logical pixels, spread so that at any device pixel
/// ratio from 1 up a blur pass takes each of Impeller's downsample paths:
/// the texture copy at a scale of 1/2 or more, the downsample shader below.
const List<double> _frostSigmas = [1, 2, 8, 14];

final GlassFace _face = GlassFace.of(
  settings: const GlassOptics(),
  appearance: WornAppearance.unlit,
  colorModels: const [],
  devicePixelRatio: 1,
  blurs: false,
);

/// Draws once with each Flutter GPU pipeline of the geometry (atlas tiles of
/// shapes and of a field, without looks, with the tint and with the whole
/// look), then rasterizes an offscreen scene over a backdrop with glass
/// shadows that draws every program glass draws with the way glass draws
/// it: each final shader as a backdrop filter, alone and over each frost
/// sigma, and painted as a layer over a solid backdrop paints it; the fake
/// glass filters, plain and source-atop in a shape; the fake glass surfaces
/// of a shape and of a field; bent content, parted and as a mesh; and what
/// the installed planning adds (`GlassPlanning.warmUp`), the copies'
/// pipelines where the frame's composer is installed.
/// The glow and every other effect of a final shader is a uniform, which
/// picks no pipeline.
///
/// Flutter GPU creates a pipeline at its first draw, on the UI thread, and
/// Impeller creates the variant a backdrop filter needs (its subpass's
/// sample count and stencil) at the filter's first draw, on the raster
/// thread; either stalls the first frame that shows glass. Nothing reaches
/// the screen. A failure is reported and leaves the layers as they would be
/// without the warm-up.
Future<void> warmLiquidGlassPipelines(
  FlutterGpuGeometryRenderer geometry,
) async {
  final images = <ui.Image>[];
  final owned = <VoidCallback>[];
  try {
    final pixelRatio =
        ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1;
    // One rounded rectangle, whose ring takes the tile pipelines.
    final shape = ShapeSet.rows(
      shapes: ShapeSet.row(
        type: RawShapeType.roundedRectangle,
        width: 8,
        height: 8,
        radius: 2,
        center: const Offset(8, 8),
      ),
      boxes: const [4, 4, 12, 12],
    );
    const reach = GlassReach(inward: 4, outward: 1);
    final field = BufferField(
      LiquidGlassField(
        samples: Float32List(2 * 2 * 4),
        columns: 2,
        rows: 2,
        origin: Offset.zero,
        step: 1,
        edge: Path()..addRect(const Rect.fromLTWH(0, 0, 1, 1)),
      ),
      layerToBuffer: (1, 0, 0, 1, 0, 0),
    );
    ui.Image? shapesAtlas;
    ui.Image? tint;
    ui.Image? material;
    for (final looks in <ShapeLooks?>[
      null,
      ShapeLooks(List.filled(8, 0), tintOnly: true),
      ShapeLooks(List.filled(8, 0), tintOnly: false),
    ]) {
      final atlas = geometry.renderAtlas(
        Tiling.shapes(
          shape,
          width: 16,
          height: 16,
          reach: reach,
          looks: looks,
        ),
      );
      switch (looks) {
        case null:
          images.add(shapesAtlas = atlas.image.clone());
        case ShapeLooks(tintOnly: true):
          images.add(tint = atlas.looks.first.clone());
        case _:
          images.add(material = atlas.looks.first.clone());
      }
      geometry.renderAtlas(
        Tiling.field(
          field,
          width: 16,
          height: 16,
          reach: reach,
          shapes: shape,
          looks: looks,
        ),
      );
    }
    FlutterGpuGeometryRenderer.flush();

    final variants = FinalShaderVariant.all;
    final programs = [
      for (final variant in variants)
        GlassShaderPrograms.cached(variant.assetKey)!,
    ];
    final drawn = <String>{...FinalShaderVariant.assetKeys};
    final fakeSurfaces = [
      for (final (key, paint) in [
        (ShaderProgram.fakeGlassSurface.key, _fakeSurface),
        (ShaderProgram.fakeGlassFieldSurface.key, _fakeFieldBody),
      ])
        if (GlassShaderPrograms.cached(key) != null) (key, paint),
    ];
    drawn.addAll([for (final (key, _) in fakeSurfaces) key]);
    final filters = <ui.ImageFilter>[];
    final finalFilters = <ui.ImageFilter>[];
    final solids = <ui.FragmentShader>[];
    for (final (index, program) in programs.indexed) {
      // Bound as a layer binds them: a draw needs every sampler its variant
      // declares.
      final shader = program.fragmentShader();
      final layout = FinalLayout(shader, variants[index]);
      putFloats(shader, layout.face, _face.face);
      layout.bind(
        shader,
        shapesAtlas!,
        atlas: shapesAtlas,
        looks: [
          for (var at = 0; at < layout.lookCount; at++)
            (layout.lookCount == 1 ? tint : material)!,
        ],
      );
      final filter = bilinearShaderFilter(shader);
      filters.add(filter);
      finalFilters.add(filter);
      for (final sigma in _frostSigmas) {
        filters.add(glassBackdropFilter(filter, sigma));
      }
      // Uniform values pick no pipeline: painted, the filter's shader draws
      // what a layer over a solid backdrop draws, whatever they hold.
      solids.add(shader);
    }
    final copies = GlassFrames.planning.warmUp?.call(
      finals: finalFilters,
      atlas: shapesAtlas!,
      copySize: _copySize,
      owned: owned,
    );
    if (copies != null) {
      filters.addAll(copies.filters);
      solids.addAll(copies.solids);
      drawn.addAll(copies.programs);
    }
    final bent = [
      for (final aberration in const [2.0, 0.0])
        (content: LiquidGlassBentContent(), aberration: aberration),
    ];
    owned.addAll([
      for (final (:content, aberration: _) in bent) content.dispose,
    ]);
    if (GlassShaderPrograms.cached(ShaderProgram.bentContent.key) != null) {
      drawn.add(ShaderProgram.bentContent.key);
    }
    final fakes = <ui.ImageFilter>[];
    for (final sigma in _frostSigmas) {
      final filter = fakeGlassBackdropFilter(
        FakeGlassLook.of(GlassOptics(blur: sigma)),
        _everyGroup.wornByNone,
      );
      if (filter == null) continue;
      fakes.add(resolveFilterEffect(filter)!.filter);
    }
    await _rasterize((key, cell) {
      final layers = <Layer>[];
      for (final filter in [...filters, ...fakes]) {
        layers.add(
          ClipRectLayer(clipRect: cell(layers.length))..append(
            BackdropFilterLayer(filter: filter)..backdropKey = key,
          ),
        );
      }
      // A fake glass layer clips its filter to its shapes.
      for (final fake in fakes) {
        final bounds = cell(layers.length);
        layers.add(
          ClipPathLayer(clipPath: _fakeGlassShape.getOuterPath(bounds))..append(
            BackdropFilterLayer(filter: fake)..backdropKey = key,
          ),
        );
      }
      // A paint or a copy reads no backdrop: the first row alone draws them.
      if (key == null) {
        for (final solid in solids) {
          layers.add(_solidPaint(solid, cell(layers.length)));
        }
        for (final (_, paint) in fakeSurfaces) {
          layers.add(paint(cell(layers.length)));
        }
        for (final layer in copies?.firstRow ?? const <CopyWarmUpLayer>[]) {
          layers.add(layer(cell(layers.length)));
        }
        for (final (:content, :aberration) in bent) {
          layers.add(
            _bentContent(
              content,
              cell(layers.length),
              aberration: aberration,
              devicePixelRatio: pixelRatio,
            ),
          );
        }
      }
      return layers;
    }, pixelRatio);
    debugWarmUpDraws = (
      filters: filters.length + 2 * fakes.length,
      copies: copies?.firstRow.length ?? 0,
      shadows: 2 * _shadowShapes.length,
      programs: drawn,
    );
  } on Object catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'liquid_glass_renderer',
        context: ErrorDescription('while warming liquid glass pipelines'),
      ),
    );
  } finally {
    for (final dispose in owned) {
      dispose();
    }
    for (final image in images) {
      image.dispose();
    }
  }
}

const _fakeGlassShape = LiquidRoundedSuperellipse(radius: 6);

final _fakeLook = FakeGlassLook.of(const GlassOptics());

// Glass that draws every group of a look, the light pass, the band outside
// it and the ring among them: the pipelines it draws with do not depend on
// the values.
const _everyGroup = GlassAppearance(
  colorModel: FixedLook(
    GlassRecipe(
      blur: BlurRecipe(
        radius: 1,
        unit: 1,
        stops: [
          (depth: 0, strength: 1),
          (depth: 1, strength: 0.5),
          (depth: 2, strength: 0.5),
          (depth: 3, strength: 0.5),
        ],
      ),
      blurFill: BlurFillRecipe(
        radius: 1,
        unit: 1,
        lighten: 0.5,
        darken: 0,
        cover: 1,
      ),
      face: FaceRecipe(
        black: 0,
        white: 1,
        saturation: 1.5,
        fill: Color(0x40FFFFFF),
        maxLuma: 1,
      ),
      bleed: BleedRecipe(
        opacity: 0.5,
        black: 0,
        white: 1,
        saturation: 1.5,
        onBright: 0,
      ),
      ringShadow: RingShadowRecipe(
        opacity: 0.5,
        offset: 1,
        strokeWidth: 1,
        blurRadius: 1,
      ),
      darkSpecular: DarkSpecularRecipe(
        amount: 0.5,
        width: 1,
        outset: 1,
        colorBias: -0.5,
        spread: 1,
      ),
      rimHighlight: RimHighlightRecipe(
        width: 1,
        diffuseWidth: 2,
        diffuseAmount: 0.5,
        diffuseSpread: 1,
        spread: 1,
        curvature: 1,
        opacity: 1,
        black: 0,
        white: 1,
        saturation: 1,
      ),
    ),
    tint: (
      lowScale: 1,
      lowBias: 0,
      lowFloor: 0,
      highScale: 1,
      highBias: 0,
      lumaWeight: 1,
    ),
  ),
);

/// A fake glass surface with its light and the band outside it, painted as
/// a fake glass layer paints them.
PictureLayer _fakeSurface(Rect bounds) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, bounds);
  final look = _fakeLook;
  final appearance = _everyGroup.wear(bounds.size);
  canvas
    ..save()
    ..translate(bounds.left, bounds.top);
  final shaders = RecordingShaders(ShaderProgram.fakeGlassSurface)..begin();
  paintFakeGlassSurfaceWithLight(
    canvas,
    shaders: shaders,
    size: bounds.size,
    shape: _fakeGlassShape,
    look: look,
    appearance: appearance,
    devicePixelRatio: 1,
  );
  canvas.restore();
  final picture = recorder.endRecording();
  shaders.dispose();
  return PictureLayer(bounds)..picture = picture;
}

PictureLayer _fakeFieldBody(Rect bounds) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, bounds)..translate(bounds.left, bounds.top);
  final field = LiquidGlassField.fromPath(
    _fakeGlassShape.getOuterPath(Offset.zero & bounds.size),
  );
  final nodes = FakeGlassFieldImage();
  final shaders = RecordingShaders(
    ShaderProgram.fakeGlassFieldSurface,
  )..begin();
  paintFakeGlassFieldBody(
    canvas,
    shaders: shaders,
    nodes: nodes.of(field),
    field: field,
    look: _fakeLook,
    appearance: _everyGroup.wear(bounds.size),
    devicePixelRatio: 1,
  );
  final picture = recorder.endRecording();
  shaders.dispose();
  nodes.dispose();
  return PictureLayer(bounds)..picture = picture;
}

/// [content] bending a white rect in [bounds], parted by [aberration].
OffsetLayer _bentContent(
  LiquidGlassBentContent content,
  Rect bounds, {
  required double aberration,
  required double devicePixelRatio,
}) {
  final layer = OffsetLayer();
  final context = OffscreenContext(layer, bounds);
  content.paint(
    context,
    Offset.zero,
    rect: bounds,
    radius: 6,
    bends: const [LiquidGlassContentBend(amount: 2, depth: 6)],
    devicePixelRatio: devicePixelRatio,
    content: (context, offset) => context.canvas.drawRect(
      bounds.shift(offset),
      Paint()..color = const Color(0xFFFFFFFF),
    ),
    parting: LiquidGlassLens(
      aberration: aberration,
      aberrationDepth: aberration,
    ),
  );
  context.finish();
  return layer;
}

/// Paints [shader] as a layer over a solid backdrop paints it: one
/// hard-edged rect, source over, into the current pass.
PictureLayer _solidPaint(ui.FragmentShader shader, Rect bounds) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder, bounds).drawRect(
    bounds,
    Paint()
      ..shader = shader
      ..isAntiAlias = false,
  );
  return PictureLayer(bounds)..picture = recorder.endRecording();
}

/// Rasterizes two rows of cells at [pixelRatio], each as wide as its
/// longest row: [build] fills a row for a backdrop key (null for the first
/// row, one shared key for the second), a layer a cell, given the rect of a
/// cell index in that row.
Future<void> _rasterize(
  List<Layer> Function(BackdropKey? key, Rect Function(int index) cell) build,
  double pixelRatio,
) async {
  final rows = [
    for (final (row, key) in [(0, null), (1, BackdropKey())])
      build(
        key,
        (index) => Rect.fromLTWH(
          index * _cell + 2,
          row * _cell + 2,
          _copySize.width,
          _copySize.height,
        ),
      ),
  ];
  final count = rows.map((row) => row.length).reduce(max);
  final bounds = Rect.fromLTWH(0, 0, _cell * count, _cell * 2);
  final root = OffsetLayer();
  final handle = LayerHandle<OffsetLayer>(root);
  try {
    root.append(PictureLayer(bounds)..picture = _backdropPicture(bounds));
    for (final row in rows) {
      row.forEach(root.append);
    }
    final pending = root.toImage(bounds, pixelRatio: pixelRatio);
    try {
      (await pending.timeout(_sceneTimeout)).dispose();
    } on TimeoutException {
      unawaited(pending.then((image) => image.dispose()));
    }
  } finally {
    handle.layer = null;
  }
}

/// The shapes glass shadows are drawn in.
const List<LiquidShape> _shadowShapes = [
  LiquidRoundedSuperellipse(radius: 6),
  LiquidRoundedRectangle(radius: 6),
  LiquidOval(),
];

/// A backdrop for the filters to read, with the shadows of each glass shape
/// over it.
ui.Picture _backdropPicture(Rect bounds) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, bounds)
    ..drawRect(bounds, Paint()..color = const Color(0xFF3A6EA5));
  var index = 0;
  for (final shape in _shadowShapes) {
    for (final offset in const [Offset(0, 2), Offset.zero]) {
      final rect = Rect.fromLTWH(index++ * _cell + 4, 4, _cell - 8, _cell - 8);
      LiquidGlassSilhouette.shape(shape, rect).paintShadows(canvas, [
        LiquidGlassShadow(
          color: const Color(0x40000000),
          offset: offset,
          blurRadius: 6,
        ),
      ]);
    }
  }
  return recorder.endRecording();
}
