import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const StampNumber({super.key}) extends StatefulWidget {
  @override
  State<StampNumber> createState() => _StampNumberState();
}

class _StampNumberState() extends State<StampNumber> {
  final _number = TextEditingController(text: 'No. 1840-7726-113');

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTextField(
    controller: _number,
    semanticLabel: 'Catalog number',
    style: const GlassTextFieldStyle(builder: _look),
  );

  static Widget _look(BuildContext context, GlassTextFieldDetails details) {
    final scale = GlassTextScale.of(context);
    return details.text(
      style: scale.resolve(
        const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
      ),
      scale: scale,
      cursorColor: BrassRim.brass,
      loupeBuilder: _loupe,
    );
  }

  // #docregion look
  static Widget _loupe(BuildContext context, GlassTextLoupeDetails details) =>
      Stack(
        fit: StackFit.expand,
        children: [
          GlassMagnifier(
            frame: details.frame,
            lens: details.lens,
            origin: details.origin,
          ),
          CustomPaint(painter: BrassRim(details.frame)),
        ],
      );
  // #enddocregion look
}

// #docregion rim
class const BrassRim(final ValueListenable<GlassFrame> frame)
    extends CustomPainter {
  this : super(repaint: frame);

  static const brass = Color(0xFFE8B84A);

  @override
  void paint(Canvas canvas, Size size) {
    final body = frame.value;
    final rect = body.rect;
    if (rect == null) return;
    final box = Rect.fromCenter(
      center: rect.center,
      width: rect.width * body.scaleX,
      height: rect.height * body.scaleY,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(box.shortestSide / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = brass.withValues(alpha: body.drawnOpacity),
    );
  }

  @override
  bool shouldRepaint(BrassRim old) => old.frame != frame;
}
// #enddocregion rim
// #enddocregion

const demo = Demo(
  child: StampNumber(),
  backdrop: Backdrop.aurora,
  height: 440,
  zoom: 2.5,
  padding: EdgeInsets.fromLTRB(24, 90, 24, 0),
);
