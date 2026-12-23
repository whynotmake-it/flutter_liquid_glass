import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Level({super.key}) extends StatefulWidget {
  @override
  State<Level> createState() => _LevelState();
}

class _LevelState() extends State<Level> {
  final _level = ValueNotifier(0.3);
  final _painted = ValueNotifier(0);
  var _built = 0;

  @override
  void dispose() {
    _level.dispose();
    _painted.dispose();
    super.dispose();
  }

  // #docregion look
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _level,
    builder: (context, level, look) => RawGlassSlider(
      value: level,
      onChanged: (level) => _level.value = level,
      semanticLabel: 'Input level',
      metrics: GlassSliderMetrics.ios.copyWith(height: 88),
      builder: _look,
    ),
  );

  Widget _look(BuildContext context, GlassSliderDetails details) {
    _built++;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _Bars(
                details.thumb,
                color: GlassDynamicColor.resolve(GlassColors.label, context),
                onPaint: () => _painted.value++,
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 104,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Count('builder', _built),
              ValueListenableBuilder(
                valueListenable: _painted,
                builder: (context, painted, _) => _Count('paint', painted),
              ),
            ],
          ),
        ),
      ],
    );
  }
  // #enddocregion look
}

// #docregion painter
class _Bars(
  final MotionSelection<GlassFrame> thumb, {
  required final Color color,
  required final VoidCallback onPaint,
}) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    WidgetsBinding.instance.addPostFrameCallback((_) => onPaint());
    final GlassFrame(:rect, :lift) = thumb.value;
    final level = rect!.center.dx;
    const step = 8.0;
    for (var x = step / 2; x < size.width; x += step) {
      final near = 1 - ((x - level).abs() / 44).clamp(0.0, 1.0);
      final reach = size.height * (0.16 + 0.12 * near + 0.24 * near * lift);
      canvas.drawLine(
        Offset(x, size.height / 2 - reach),
        Offset(x, size.height / 2 + reach),
        Paint()
          ..color = x <= level
              ? const Color(0xFFFF5A36)
              : color.withValues(alpha: 0.22)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Bars oldDelegate) =>
      thumb != oldDelegate.thumb || color != oldDelegate.color;
}
// #enddocregion painter

class const _Count(final String name, final int count) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: '$count',
      style: const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      children: [
        TextSpan(
          text: '  $name',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ],
    ),
    style: TextStyle(
      color: GlassDynamicColor.resolve(GlassColors.label, context),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Level(),
  height: 340,
  padding: EdgeInsets.fromLTRB(56, 40, 56, 100),
);
