import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
final class const HalftoneEdges(final GlassRenderer glass)
    extends GlassRenderer {
  // #docregion look
  @override
  Widget buildScrollEdge(
    BuildContext context,
    GlassScrollEdgeDetails details,
  ) => ScrollEdgeBand(
    details: details,
    paint: CustomPaint(painter: _Halftone(details)),
  );
  // #enddocregion look

  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) =>
      glass.buildSurface(context, details);

  @override
  Widget buildGroup(BuildContext context, GlassGroupDetails details) =>
      glass.buildGroup(context, details);

  @override
  Widget buildMagnifier(BuildContext context, GlassMagnifierDetails details) =>
      glass.buildMagnifier(context, details);

  @override
  Widget buildBackdropFill(
    BuildContext context,
    GlassBackdropFillDetails details,
  ) => glass.buildBackdropFill(context, details);

  @override
  bool operator ==(Object other) =>
      other is HalftoneEdges && other.glass == glass;

  @override
  int get hashCode => glass.hashCode;
}

class _Halftone(final GlassScrollEdgeDetails details) extends CustomPainter {
  this : super(repaint: details.presence);

  static const double _pitch = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = details.background;
    final top = details.edge == AxisDirection.up;
    final rows = (size.height / _pitch).ceil();
    for (var row = 0; row < rows; row++) {
      final inward = (row + 0.5) * _pitch;
      final cover = 1.3 - inward / size.height;
      final radius = _pitch * 0.85 * cover * details.presence.value;
      final y = top ? inward : size.height - inward;
      for (
        var x = row.isEven ? 0.0 : _pitch / 2;
        x < size.width + _pitch;
        x += _pitch
      ) {
        canvas.drawCircle(Offset(x, y), math.max(0, radius), ink);
      }
    }
  }

  @override
  bool shouldRepaint(_Halftone old) => old.details != details;
}

class const ZinePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassRendererScope(
    renderer: HalftoneEdges(GlassRendererScope.of(context)),
    child: GlassPageScaffold(
      navigationBar: const GlassNavigationBar(title: Text('Zine 14')),
      child: GlassContentScroll(
        edgeEffects: const GlassScrollEdgeEffects(top: .soft, bottom: .soft),
        child: ListView(
          children: [
            for (final photo in Photo.values)
              Image(image: photo.image, height: 230, fit: BoxFit.cover),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: ZinePage(), frame: DemoFrame.phone, height: 480);
