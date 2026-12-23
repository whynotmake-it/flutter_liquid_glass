import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion renderer
class const InkRenderer() extends GlassRenderer {
  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
    final dark = GlassTraits.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF26241F) : const Color(0xFFFFFBEF);
    return buildHighlights(
      context,
      details,
      _InkBody(
        frame: details.frame,
        fill: Color.alphaBlend(details.glass.tint ?? paper, paper),
        ink: dark ? const Color(0xFFFFF4D6) : const Color(0xFF1D1B16),
        casts: details.role != GlassRole.track,
        child: details.child,
      ),
    );
  }
}
// #enddocregion renderer

// #docregion body
class const _InkBody({
  required final ValueListenable<GlassFrame> frame,
  required final Color fill,
  required final Color ink,
  required final bool casts,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderInk createRenderObject(BuildContext context) =>
      _RenderInk(frame, fill, ink, casts);

  @override
  void updateRenderObject(BuildContext context, _RenderInk renderObject) =>
      renderObject.update(frame, fill, ink, casts);
}

class _RenderInk(
  var ValueListenable<GlassFrame> _frame,
  var Color _fill,
  var Color _ink,
  var bool _casts,
) extends RenderProxyBox {
  void update(
    ValueListenable<GlassFrame> frame,
    Color fill,
    Color ink,
    bool casts,
  ) {
    if (attached) _frame.removeListener(_changed);
    _frame = frame;
    if (attached) _frame.addListener(_changed);
    _fill = fill;
    _ink = ink;
    _casts = casts;
    _changed();
  }

  void _changed() {
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _frame.value.drawnOpacity < 1;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frame.addListener(_changed);
  }

  @override
  void detach() {
    _frame.removeListener(_changed);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final frame = _frame.value;
    final opacity = frame.drawnOpacity;
    if (opacity == 0) return;
    final body = GlassBody.of(frame, size);
    final lift = frame.drawnLift;
    final ink = _ink.withValues(alpha: opacity);
    final fill = Color.lerp(_fill, frame.tint ?? _fill, frame.drawnTintAmount)!;
    body.paintIn(context.canvas, offset, (canvas) {
      final edge = body.edge;
      if (_casts) {
        canvas.drawPath(
          edge.shift(Offset(0, 3 + 4 * lift)),
          Paint()..color = lift > 0 ? ink.withValues(alpha: 0.25) : ink,
        );
      }
      canvas
        ..drawPath(
          edge,
          Paint()
            ..color = fill.withValues(
              alpha: fill.a * opacity * (1 - 0.6 * lift),
            ),
        )
        ..drawPath(
          edge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = ink,
        );
    });
    void content(PaintingContext context, Offset offset) =>
        context.pushClipPath(
          needsCompositing,
          offset,
          body.drawnRect,
          body.edgeInBox,
          (context, offset) {
            final toBox = body.childToBox;
            if (toBox == null) return super.paint(context, offset);
            context.pushTransform(needsCompositing, offset, toBox, super.paint);
          },
        );
    if (opacity == 1) return content(context, offset);
    context.pushOpacity(offset, (255 * opacity).round(), content);
  }
}
// #enddocregion body

class const Desk({super.key}) extends StatefulWidget {
  @override
  State<Desk> createState() => _DeskState();
}

class _DeskState() extends State<Desk> {
  static const _orange = Color(0xFFFF8A3D);
  var _inked = true;
  var _level = 0.6;
  var _loop = true;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassRendererScope(
    renderer: _inked ? const InkRenderer() : const LiquidGlassRenderer(),
    child: SizedBox(
      width: 330,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 22,
        children: [
          GlassSegmentedControl<bool>(
            groupValue: _inked,
            onChanged: (inked) => setState(() => _inked = inked),
            segments: const [
              GlassSegment(value: false, label: Text('Glass')),
              GlassSegment(value: true, label: Text('Ink')),
            ],
          ),
          Row(
            spacing: 14,
            children: [
              GlassButton(
                onPressed: () {},
                semanticLabel: 'Record',
                child: const Icon(CupertinoIcons.mic_fill),
              ),
              GlassButton(
                onPressed: () {},
                style: GlassButton.styleFrom(backgroundColor: _orange),
                child: const Text('Send'),
              ),
              const Spacer(),
              const Text('Loop'),
              GlassSwitch(
                value: _loop,
                semanticLabel: 'Loop',
                onChanged: (loop) => setState(() => _loop = loop),
              ),
            ],
          ),
          GlassSlider(
            value: _level,
            semanticLabel: 'Level',
            onChanged: (level) => setState(() => _level = level),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Desk(),
  height: 380,
  zoom: 1.8,
);
