import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Outbox({super.key}) extends StatelessWidget {
  static const _grace = Duration(seconds: 3);

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: GlassButton.prominent(
      onPressed: () => showGlassToast(
        context: context,
        duration: _grace,
        builder: (context, toast) =>
            UnsendToast(within: _grace, onUnsend: toast.dismiss),
      ),
      child: const Text('Send'),
    ),
  );
}

// #docregion look
/// A toast of an app's own: the ring around Unsend runs out with the time
/// left to press it.
class const UnsendToast({
  required final Duration within,
  required final VoidCallback onUnsend,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 6, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const GlassDefaultTextStyle(
            role: GlassTextRole.headline,
            child: Text('Sent to Ida'),
          ),
          GlassToastAction(
            child: GlassButton.plain(
              onPressed: onUnsend,
              semanticLabel: 'Unsend',
              child: TweenAnimationBuilder(
                tween: Tween<double>(begin: 1, end: 0),
                duration: within,
                builder: (context, left, _) =>
                    CustomPaint(painter: _Ring(left), size: const Size(34, 34)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion look

class const _Ring(final double left) extends CustomPainter {
  static const _color = Color(0xFFFFD95A);

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(2);
    final pen = Paint()
      ..color = _color.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawOval(ring, pen)
      ..drawArc(
        ring,
        -math.pi / 2,
        -2 * math.pi * left,
        false,
        pen..color = _color,
      );
    final middle = ring.center;
    canvas.drawPath(
      Path()
        ..moveTo(middle.dx + 6, middle.dy + 5)
        ..arcToPoint(
          Offset(middle.dx + 1, middle.dy - 4),
          radius: const Radius.circular(5),
          clockwise: false,
        )
        ..lineTo(middle.dx - 7, middle.dy - 4)
        ..moveTo(middle.dx - 3, middle.dy - 8)
        ..lineTo(middle.dx - 7, middle.dy - 4)
        ..lineTo(middle.dx - 3, middle.dy),
      pen..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) => left != oldDelegate.left;
}
// #enddocregion

const demo = Demo(
  child: Outbox(),
  backdrop: Backdrop.aurora,
  height: 340,
  zoom: 1.7,
  brightness: Brightness.dark,
);
