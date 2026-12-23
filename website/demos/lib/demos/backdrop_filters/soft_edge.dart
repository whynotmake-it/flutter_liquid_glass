import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';

// #docregion
class const SoftEdge({super.key, required final Color page, super.child})
    extends SingleChildRenderObjectWidget {
  // #docregion look
  LiquidGlassFrostBand get _band => LiquidGlassFrostBand.soft(
    sigma: 6,
    edge: AxisDirection.up,
    fadeColor: page,
    fadeStart: 0.35,
  );

  // #enddocregion look
  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderSoftEdge(_band, MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderSoftEdge renderObject) =>
      renderObject
        ..band = _band
        ..devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
}

// #docregion look
class RenderSoftEdge(var LiquidGlassFrostBand _band, var double _ratio)
    extends RenderProxyBox
    with LiquidGlassBackdropFilterHost {
  final _filter = LayerHandle<LiquidGlassBackdropFilterLayer>();

  // #enddocregion look
  LiquidGlassFrostBand get band => _band;
  set band(LiquidGlassFrostBand value) {
    if (value == _band) return;
    _band = value;
    markNeedsPaint();
  }

  double get devicePixelRatio => _ratio;
  set devicePixelRatio(double value) {
    if (value == _ratio) return;
    _ratio = value;
    markNeedsPaint();
  }

  // #docregion look
  @override
  LiquidGlassBackdropFilterLayer? get backdropFilterLayer => _filter.layer;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final rect = offset & size;
    final layer =
        (_filter.layer ??= LiquidGlassBackdropFilterLayer(
            effect: _band,
            clip: rect,
          ))
          ..effect = _band
          ..clip = rect;
    context.pushLayer(layer, (context, offset) {
      _band.paintOver(context.canvas, rect, devicePixelRatio: _ratio);
    }, offset);
    super.paint(context, offset);
  }

  @override
  void dispose() {
    _filter.layer = null;
    super.dispose();
  }
}
// #enddocregion look
// #enddocregion

class const NotesPage({super.key}) extends StatelessWidget {
  static const _page = Color(0xFFF6F2E8);
  static const _ink = Color(0xFF2A2415);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _page,
    child: Stack(
      children: [
        ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 110, 24, 24),
          itemCount: 24,
          separatorBuilder: (context, i) => const ColoredBox(
            color: Color(0x1F2A2415),
            child: SizedBox(height: 1),
          ),
          itemBuilder: (context, i) => SizedBox(
            height: 58,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _notes[i % _notes.length],
                style: const TextStyle(fontSize: 21, color: _ink),
              ),
            ),
          ),
        ),
        const SoftEdge(
          page: _page,
          child: SizedBox(
            height: 110,
            width: double.infinity,
            child: Align(
              alignment: Alignment(-0.87, -0.2),
              child: Text(
                'Workshop',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

const _notes = [
  'Sharpen the block plane',
  'Order 6 mm dowels',
  'Oil the walnut top',
  'Plane the drawer fronts',
  'Return the clamps to Mira',
  'Fix the vise handle',
  'Cut test joints in pine',
];

const demo = Demo(
  child: NotesPage(),
  frame: DemoFrame.bare,
  width: 440,
  height: 420,
  brightness: Brightness.light,
);
