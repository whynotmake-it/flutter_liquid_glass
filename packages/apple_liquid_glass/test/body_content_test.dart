import 'dart:ui' as ui;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/surfaces/body_content.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = Size(100, 44);
const _rootKey = Key('root');
const _contentKey = Key('content');

void main() {
  Widget app(GlassFrame frame) => Center(
    child: RepaintBoundary(
      key: _rootKey,
      child: SizedBox.fromSize(
        size: _size,
        child: _Content(
          frame: frame,
          child: const RepaintBoundary(
            key: _contentKey,
            child: ColoredBox(color: Color(0xFF0000FF)),
          ),
        ),
      ),
    ),
  );

  ContainerLayer layerOf(WidgetTester tester, Key key) =>
      tester.renderObject<RenderRepaintBoundary>(find.byKey(key)).debugLayer!;

  testWidgets('content at rest is pushed through no layer of its own', (
    tester,
  ) async {
    await tester.pumpWidget(app(const GlassFrame()));
    expect(_children(layerOf(tester, _rootKey)), [
      same(layerOf(tester, _contentKey)),
    ]);
  });

  testWidgets('content fades, then moves, then blurs with a decal edge, and '
      'keeps its layers from frame to frame', (tester) async {
    (OpacityLayer, TransformLayer, ImageFilterLayer) chain() {
      final opacity = _only<OpacityLayer>(layerOf(tester, _rootKey));
      final transform = _only<TransformLayer>(opacity);
      final blur = _only<ImageFilterLayer>(transform);
      expect(_children(blur), [same(layerOf(tester, _contentKey))]);
      return (opacity, transform, blur);
    }

    const first = GlassFrame(
      rect: Rect.fromLTWH(10, 0, 100, 44),
      opacity: 0.5,
      contentBlur: 3,
    );
    await tester.pumpWidget(app(first));
    final (opacity, transform, blur) = chain();
    expect(opacity.alpha, 128);
    expect(transform.transform, GlassBody.of(first, _size).childToBox);
    expect(blur.imageFilter, _decalBlur(3));

    const second = GlassFrame(
      rect: Rect.fromLTWH(20, 0, 100, 44),
      scaleX: 1.1,
      opacity: 0.25,
      contentBlur: 5,
    );
    await tester.pumpWidget(app(second));
    final again = chain();
    expect(again.$1, same(opacity));
    expect(again.$2, same(transform));
    expect(again.$3, same(blur));
    expect(opacity.alpha, 64);
    expect(transform.transform, GlassBody.of(second, _size).childToBox);
    expect(blur.imageFilter, _decalBlur(5));
  });

  testWidgets('content pushes only the layers its frame applies, and none '
      'once it rests or is gone', (tester) async {
    await tester.pumpWidget(
      app(const GlassFrame(rect: Rect.fromLTWH(10, 0, 100, 44))),
    );
    final moved = _only<TransformLayer>(layerOf(tester, _rootKey));
    expect(_children(moved), [same(layerOf(tester, _contentKey))]);

    await tester.pumpWidget(app(const GlassFrame(contentBlur: 2)));
    final blurred = _only<ImageFilterLayer>(layerOf(tester, _rootKey));
    expect(blurred.imageFilter, _decalBlur(2));
    expect(_children(blurred), [same(layerOf(tester, _contentKey))]);

    await tester.pumpWidget(app(const GlassFrame()));
    expect(_children(layerOf(tester, _rootKey)), [
      same(layerOf(tester, _contentKey)),
    ]);

    // A spring easing the blur out ends under the floor, where a blur draws
    // nothing visible: no layer.
    await tester.pumpWidget(app(const GlassFrame(contentBlur: 0.04)));
    expect(_children(layerOf(tester, _rootKey)), [
      same(layerOf(tester, _contentKey)),
    ]);
    await tester.pumpWidget(
      app(const GlassFrame(contentBlur: GlassFrame.blurFloor)),
    );
    expect(
      _only<ImageFilterLayer>(layerOf(tester, _rootKey)).imageFilter,
      _decalBlur(GlassFrame.blurFloor),
    );

    await tester.pumpWidget(
      app(
        const GlassFrame(
          rect: Rect.fromLTWH(10, 0, 100, 44),
          opacity: 0,
          contentBlur: 2,
        ),
      ),
    );
    expect(_children(layerOf(tester, _rootKey)), isEmpty);
  });
}

List<Layer> _children(ContainerLayer layer) => [
  for (var child = layer.firstChild; child != null; child = child.nextSibling)
    child,
];

T _only<T extends Layer>(ContainerLayer parent) {
  final children = _children(parent);
  expect(children, [isA<T>()]);
  return children.single as T;
}

ui.ImageFilter _decalBlur(double sigma) =>
    ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal);

/// Content that paints through [GlassContentLayers] as a body's painter
/// does, compositing through its child as a union member's content does.
class const _Content({required final GlassFrame frame, required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderContent createRenderObject(BuildContext context) =>
      _RenderContent(frame);

  @override
  void updateRenderObject(BuildContext context, _RenderContent renderObject) {
    renderObject.frame = frame;
  }
}

class _RenderContent(var GlassFrame _frame)
    extends RenderProxyBox
    with RenderGlassBodyContent {
  late final _layers = GlassContentLayers(this);

  GlassFrame get frame => _frame;
  set frame(GlassFrame value) {
    if (value == _frame) return;
    _frame = value;
    markNeedsPaint();
  }

  @override
  GlassFrame get bodyFrame => _frame;

  @override
  void dispose() {
    _layers.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      _layers.paintFaded(context, offset, _frame.opacity, _paintMoved);

  void _paintMoved(PaintingContext context, Offset offset) => _layers
      .paintContent(context, offset, GlassBody.of(_frame, size), super.paint);
}
