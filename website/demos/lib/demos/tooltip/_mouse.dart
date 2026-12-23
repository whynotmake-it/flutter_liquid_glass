import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// Draws the arrow of the mouse a recording moves, which has no screen to
/// draw one; a live view shows the reader's own.
class const MouseArrow({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<MouseArrow> createState() => _MouseArrowState();
}

class _MouseArrowState() extends State<MouseArrow> {
  final _at = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => kIsWeb
      ? widget.child
      : MouseRegion(
          opaque: false,
          onHover: (event) => _at.value = event.localPosition,
          onExit: (_) => _at.value = null,
          child: OverlayPortal.overlayChildLayoutBuilder(
            controller: OverlayPortalController()..show(),
            overlayChildBuilder: (context, info) => IgnorePointer(
              child: Transform(
                transform: info.childPaintTransform,
                child: CustomPaint(painter: _Arrow(_at), size: Size.infinite),
              ),
            ),
            child: widget.child,
          ),
        );
}

class _Arrow(final ValueNotifier<Offset?> at) extends CustomPainter {
  this : super(repaint: at);

  @override
  void paint(Canvas canvas, Size size) {
    final tip = at.value;
    if (tip == null) return;
    final arrow = Path()
      ..addPolygon(const [
        Offset.zero,
        Offset(0, 14.5),
        Offset(3.4, 11.4),
        Offset(5.7, 16.7),
        Offset(8.1, 15.6),
        Offset(5.8, 10.5),
        Offset(10.3, 10.3),
      ], true);
    canvas
      ..translate(tip.dx, tip.dy)
      ..drawShadow(arrow, const Color(0xFF000000), 2, true)
      ..drawPath(
        arrow,
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(arrow, Paint()..color = const Color(0xFF000000));
  }

  @override
  bool shouldRepaint(_Arrow oldDelegate) => at != oldDelegate.at;
}
