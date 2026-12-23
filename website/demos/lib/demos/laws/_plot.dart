import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// One value of a law that a [LawPlot] draws.
class const Line(
  final String name,
  final GlassDynamicColor color,
  final double Function() read,
);

/// What a law moves, over a photo, beside its [plot]; above it on a narrow
/// page.
class const LawStage({
  required final Photo photo,
  required final Widget child,
  required final Widget plot,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth > 1.35 * constraints.maxHeight;
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: wide ? 9 : 11,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(image: photo.image, fit: BoxFit.cover),
                  Center(child: child),
                ],
              ),
            ),
          ),
          Expanded(
            flex: wide ? 11 : 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Backdrop.page.build(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 18, 8),
                  child: plot,
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Draws [lines] while [law] moves, from the moment it leaves its rest.
class const LawPlot({
  required final Motion law,
  required final List<Line> lines,
  final double seconds = 1,

  /// The values at the bottom and at the top of the plot.
  final double low = -0.1,
  final double high = 1.15,

  /// The values that get a rule, with their labels.
  final List<(double, String)> rules = const [(0, '0'), (1, '1')],
  super.key,
}) extends StatefulWidget {
  @override
  State<LawPlot> createState() => _LawPlotState();
}

class _LawPlotState() extends State<LawPlot> {
  final _course = _Course();
  late final _time = widget.law.select((law) => law.now);

  @override
  void initState() {
    super.initState();
    _time.addListener(_sample);
  }

  @override
  void dispose() {
    _time.removeListener(_sample);
    _course.dispose();
    super.dispose();
  }

  void _sample() => _course.add(
    widget.law.now,
    [for (final line in widget.lines) line.read()],
    rests: widget.law.isSettled,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      Wrap(
        spacing: 14,
        runSpacing: 2,
        children: [
          for (final line in widget.lines)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: line.color.resolveFrom(context),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: 9),
                ),
                Text(
                  line.name,
                  style: TextStyle(
                    fontSize: 13,
                    color: GlassColors.label.resolveFrom(context),
                  ),
                ),
              ],
            ),
        ],
      ),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _PlotPainter(
            _course,
            widget,
            colors: [
              for (final line in widget.lines) line.color.resolveFrom(context),
            ],
            ink: GlassColors.label.resolveFrom(context),
          ),
        ),
      ),
    ],
  );
}

class _Course() extends ChangeNotifier {
  final samples = <(double, List<double>)>[];
  var _from = 0.0;
  var _rested = true;

  void add(double now, List<double> values, {required bool rests}) {
    if (_rested) {
      samples.clear();
      _from = now;
    }
    _rested = rests;
    samples.add((now - _from, values));
    notifyListeners();
  }
}

class _PlotPainter(
  final _Course course,
  final LawPlot plot, {
  required final List<Color> colors,
  required final Color ink,
}) extends CustomPainter {
  this : super(repaint: course);

  @override
  void paint(Canvas canvas, Size size) {
    const foot = 18.0;
    final labels = [
      for (final (value, text) in plot.rules) (value, _text(text)),
    ];
    final left =
        8 + labels.fold<double>(0, (w, l) => l.$2.width > w ? l.$2.width : w);
    final area = Rect.fromLTRB(left, 0, size.width, size.height - foot);
    double x(double t) => area.left + area.width * t / plot.seconds;
    double y(double v) =>
        area.bottom - area.height * (v - plot.low) / (plot.high - plot.low);

    final rule = Paint()..color = ink.withValues(alpha: 0.2);
    for (final (value, label) in labels) {
      canvas.drawLine(
        Offset(left, y(value)),
        Offset(area.right, y(value)),
        rule,
      );
      label.paint(
        canvas,
        Offset(left - 8 - label.width, y(value) - label.height / 2),
      );
      label.dispose();
    }
    final step = plot.seconds > 2 ? 1.0 : 0.5;
    final fine = step / 5;
    for (var i = 0; i * fine <= plot.seconds + 1e-6; i++) {
      final at = Offset(x(i * fine), area.bottom);
      final whole = i % 5 == 0;
      canvas.drawLine(at, at.translate(0, whole ? -7 : -3), rule);
      if (!whole || i == 0) continue;
      final label = _text('${_short(i * fine)} s');
      label
        ..paint(
          canvas,
          Offset(
            (at.dx - label.width / 2).clamp(0, size.width - label.width),
            at.dy + 4,
          ),
        )
        ..dispose();
    }

    final shown = course.samples.takeWhile((s) => s.$1 <= plot.seconds);
    if (shown.isEmpty) return;
    for (final (i, color) in colors.indexed.toList().reversed) {
      final line = Path();
      var last = Offset.zero;
      for (final (n, (t, values)) in shown.indexed) {
        last = Offset(x(t), y(values[i]));
        n == 0 ? line.moveTo(last.dx, last.dy) : line.lineTo(last.dx, last.dy);
      }
      canvas
        ..drawPath(
          line,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawCircle(last, 4.5, Paint()..color = color);
    }
  }

  static String _short(double seconds) => seconds == seconds.roundToDouble()
      ? '${seconds.round()}'
      : seconds.toStringAsFixed(1);

  TextPainter _text(String text) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        color: ink.withValues(alpha: 0.62),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(_PlotPainter old) =>
      course != old.course || ink != old.ink || plot.lines != old.plot.lines;
}
