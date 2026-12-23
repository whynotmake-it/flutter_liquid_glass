import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RuledPaper({super.key}) extends StatefulWidget {
  @override
  State<RuledPaper> createState() => _RuledPaperState();
}

class _RuledPaperState() extends State<RuledPaper> {
  final _scroll = ScrollController();
  final _text = TextEditingController(
    text:
        'Lemon cake\n'
        '3 eggs\n'
        '120 g sugar\n'
        '200 g flour\n'
        'Peel of two lemons\n'
        'A pinch of salt\n'
        '35 minutes at 180 degrees\n'
        'Cool it in the tin',
  );

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) {
    final scale = GlassTextScale.of(context);
    const style = TextStyle(
      fontSize: 18,
      height: 1.6,
      color: Color(0xFF26324A),
    );
    return SizedBox(
      height: 172,
      child: RawGlassTextField(
        controller: _text,
        scrollController: _scroll,
        maxLines: null,
        expands: true,
        semanticLabel: 'Recipe',
        builder: (context, details) => CustomPaint(
          painter: RuledPainter(_scroll, scale.scaler.scale(18) * 1.6),
          child: Padding(
            padding: const EdgeInsets.only(left: 52, right: 16),
            child: details.text(
              style: scale.resolve(style),
              scale: scale,
              cursorColor: RuledPainter.margin,
              loupeBuilder: GlassTextLoupe.builder,
            ),
          ),
        ),
      ),
    );
  }
  // #enddocregion look
}

class const RuledPainter(final ScrollController scroll, final double line)
    extends CustomPainter {
  this : super(repaint: scroll);

  static const margin = Color(0xFFD8475E);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas
      ..clipRect(box)
      ..drawRect(box, Paint()..color = const Color(0xFFFFFCF2));
    final rule = Paint()..color = const Color(0x553A74C4);
    final offset = scroll.hasClients ? scroll.offset % line : 0.0;
    for (var y = line - offset; y < size.height; y += line) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(
      const Offset(40, 0),
      Offset(40, size.height),
      Paint()..color = margin,
    );
  }

  @override
  bool shouldRepaint(RuledPainter old) =>
      old.scroll != scroll || old.line != line;
}
// #enddocregion

const demo = Demo(child: RuledPaper(), height: 420, zoom: 2.1);
