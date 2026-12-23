import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

/// Paper, two pens and a marker, and lines no ruler has touched.
abstract final class Ink {
  static const paper = Color(0xFFF8F2E4);
  static const blue = Color(0xFF223A7A);
  static const red = Color(0xFFE2452C);
  static const pencil = Color(0xFF8A8377);
  static const marker = Color(0xFFFFDF3D);
  static const tape = Color(0xFF7CCBB0);

  static Paint pen(Color color, [double width = 2]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Between -1 and 1, the same for the same [seed] and [index]: a hand that
  /// shakes, but in the same place every frame.
  static double shake(int seed, int index) =>
      math.sin(seed * 12.9898 + index * 78.233) * 43758.5453 % 2 - 1;

  /// A smooth stroke through [points]; a point given twice is a corner.
  static Path through(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i + 1 < points.length; i++) {
      final before = points[math.max(0, i - 1)];
      final from = points[i];
      final to = points[i + 1];
      final after = points[math.min(points.length - 1, i + 2)];
      final out = from + (to - before) / 6;
      final into = to - (after - from) / 6;
      path.cubicTo(out.dx, out.dy, into.dx, into.dy, to.dx, to.dy);
    }
    return path;
  }

  static Path line(Offset from, Offset to, int seed) {
    final across = (to - from).distance;
    final normal = Offset(from.dy - to.dy, to.dx - from.dx) / across;
    return through([
      for (var i = 0; i <= 4; i++)
        Offset.lerp(from, to, i / 4)! +
            normal * shake(seed, i) * math.min(1.6, across * 0.03),
    ]);
  }

  /// Once around [rect] and a little further, as a pen circles a word.
  static Path loop(Rect rect, int seed) => through([
    for (var i = 0; i <= 13; i++)
      rect.center +
          Offset(
            math.cos(-2.2 + i * 0.56) *
                rect.width /
                2 *
                (1 + 0.05 * shake(seed, i) + 0.012 * i),
            math.sin(-2.2 + i * 0.56) *
                rect.height /
                2 *
                (1 + 0.07 * shake(seed, i + 40)),
          ),
  ]);

  /// Up and down across [rect], as a pencil fills a shape.
  static Path scribble(Rect rect, int seed, {double step = 5}) => through([
    for (var i = 0; i * step <= rect.width; i++)
      Offset(
        rect.left + i * step,
        (i.isEven ? rect.bottom : rect.top) + 2.5 * shake(seed, i),
      ),
  ]);

  static Path box(Rect rect, int seed) => Path()
    ..addPath(line(rect.topLeft, rect.topRight, seed), Offset.zero)
    ..addPath(line(rect.topRight, rect.bottomRight, seed + 1), Offset.zero)
    ..addPath(line(rect.bottomRight, rect.bottomLeft, seed + 2), Offset.zero)
    ..addPath(line(rect.bottomLeft, rect.topLeft, seed + 3), Offset.zero);

  /// The first [share] of [path], stroke after stroke.
  static Path part(Path path, double share) {
    if (share >= 1) return path;
    final strokes = path.computeMetrics().toList();
    var left = share * strokes.fold(0.0, (sum, one) => sum + one.length);
    final drawn = Path();
    for (final stroke in strokes) {
      if (left <= 0) break;
      drawn.addPath(stroke.extractPath(0, left), Offset.zero);
      left -= stroke.length;
    }
    return drawn;
  }
}

/// Runs from 0 to 1 while a line draws itself, and back as it is rubbed out.
class const Drawing({
  required final bool on,
  required final Widget Function(BuildContext context, double drawn) builder,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(end: on ? 1.0 : 0.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: on ? 420 : 160),
    curve: Curves.easeInOut,
    builder: (context, drawn, _) => builder(context, drawn),
  );
}

/// Text in the planner's own hand: one pen stroke after another, no font.
class const Handwriting(
  final String text, {
  final double size = 20,
  final Color color = Ink.blue,
  final bool readsAloud = true,
  super.key,
}) extends StatelessWidget {
  /// How wide [text] is at [size].
  static double widthOf(String text, double size) =>
      _Hand.widthOf(text) * size / _Hand.em;

  @override
  Widget build(BuildContext context) {
    final drawn = MediaQuery.textScalerOf(context).scale(size);
    return Semantics(
      label: readsAloud ? text : null,
      child: CustomPaint(
        painter: _Hand(text, drawn, color),
        size: Size(widthOf(text, drawn), drawn * 1.3),
      ),
    );
  }
}

class const _Hand(final String text, final double size, final Color color)
    extends CustomPainter {
  static const double em = 20;

  // Two base 36 digits a point, x and y: capitals from 2 to k, small letters
  // from b, descenders to r. A point given twice is a corner.
  static const _strokes = {
    'a': '8d5b1e1i4k8g 8b8hak',
    'b': '121b1k 1f5b8e8h5k1i',
    'c': '8d5b1e1i4k8i',
    'd': '8e5b1e1i4k8g 828c8hak',
    'e': '1g7f7c4b1e1i4k8i',
    'f': '8352373k 0b7b',
    'g': '8d5b1e1h4j8f 8b8m5r1p',
    'h': '121b1k 1f4b7d7k',
    'i': '1b1h2k 1617',
    'j': '3b3n0r 3637',
    'k': '121k 7b1g1g7k',
    'l': '121h3k',
    'm': '1b1k 1f3b6d6k 6f8bbdbk',
    'n': '1b1k 1f4b7d7k',
    'o': '4b1e1i4k7i7e4b3c',
    'p': '1b1r 1e5b8e8h5k1i',
    'q': '8d5b1e1i4k8g 8b8r',
    'r': '1b1k 1f3c6b',
    's': '7c4b1d3f6g7i4k1i',
    't': '353h5k7j 0b7b',
    'u': '1b1h4k7g 7b7h9k',
    'v': '0b4k4k8b',
    'w': '0b3k3k6d6d9k9kcb',
    'x': '0b7k 7b0k',
    'y': '0b4j 8b4j1r',
    'z': '0b7b7b0k0k8k',
    'A': '0k5252ak 2e8e',
    'B': '121k 1262856a1a 6a9d8i5k1k',
    'C': 'a562171f6kah',
    'D': '121k 1263a99g5k1k',
    'E': '9212121k1k9k 1a7a',
    'F': '9212121k 1a7a',
    'G': 'a562171f5kaiacac6c',
    'H': '121k 929k 1b9a',
    'I': '222k',
    'J': '727g4k0h',
    'K': '121k 921c1c9k',
    'L': '121k1k8k',
    'M': '0k22226e6ea2a2ck',
    'N': '1k12129k9k92',
    'O': '62181f6kbfb76251',
    'P': '121k 1273977b1c',
    'Q': '62181f6kbfb762 7gbl',
    'R': '121k 1273977b1c 5c9k',
    'S': '9552164a8d8i4k0h',
    'T': '02a2 525k',
    'U': '121f5k9f92',
    'V': '025k5ka2',
    'W': '023k3k68689k9kc2',
    'X': '029k 920k',
    'Y': '025b5ba2 5b5k',
    'Z': '0292920k0k9k',
    '0': '52181f5k9f975242',
    '1': '1642424k',
    '2': '1552866c0k0k9k',
    '3': '1372864a4a8d7j3k0i',
    '4': '620e0e9e 797k',
    '5': '8222221a588c7i3k0i',
    '6': '72281f4k8g5c1f',
    '7': '0282823k',
    '8': '4a1542854a0f4k9f4a',
    '9': '8642174b86866k',
    '.': '1j1k',
    ',': '2j1m',
    "'": '1216',
    '-': '1f6f',
    '+': '1f9f 5b5j',
    ':': '1d1e 1j1k',
    '!': '121f 1j1k',
    '/': '0n62',
  };

  static List<List<Offset>> _pointsOf(String letter) => [
    for (final stroke in (_strokes[letter] ?? '').split(' '))
      if (stroke.isNotEmpty)
        [
          for (var i = 0; i + 1 < stroke.length; i += 2)
            Offset(
              int.parse(stroke[i], radix: 36).toDouble(),
              int.parse(stroke[i + 1], radix: 36).toDouble(),
            ),
        ],
  ];

  static double _advance(String letter) {
    final strokes = _pointsOf(letter);
    if (strokes.isEmpty) return 7;
    return 3.2 +
        strokes.expand((stroke) => stroke).map((at) => at.dx).reduce(math.max);
  }

  static double widthOf(String text) =>
      text.split('').fold(1, (width, letter) => width + _advance(letter));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(this.size / em);
    final pen = Ink.pen(color, 1.7);
    var x = 1.0;
    for (final (i, letter) in text.split('').indexed) {
      final seed = letter.codeUnitAt(0) + i * 7;
      final lift = Offset(x, 0.7 * Ink.shake(seed, 1));
      for (final stroke in _pointsOf(letter)) {
        canvas.drawPath(
          Ink.through([
            for (final (j, at) in stroke.indexed)
              lift +
                  Offset(
                    at.dx +
                        (16 - at.dy) * 0.12 +
                        0.35 * Ink.shake(seed, at.dx.toInt() + 9 * j),
                    at.dy + 0.35 * Ink.shake(seed, at.dy.toInt() + 5 * j),
                  ),
          ]),
          pen,
        );
      }
      x += _advance(letter);
    }
  }

  @override
  bool shouldRepaint(_Hand oldDelegate) =>
      text != oldDelegate.text ||
      size != oldDelegate.size ||
      color != oldDelegate.color;
}

/// Dotted paper with a strip of tape at its head.
class const DottedPaper({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Ink.paper,
    child: CustomPaint(painter: const _Dots(), child: child),
  );
}

class const _Dots() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = const Color(0x38665C48);
    for (var y = 9.0; y < size.height; y += 18) {
      for (var x = 9.0; x < size.width; x += 18) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots oldDelegate) => false;
}

// #docregion calendar
/// A month in a planner: the picked day gets a red ring, the days behind it a
/// pencil stroke each.
class const PaperCalendar({
  required final DateTime value,
  required final DateTime today,
  required final ValueChanged<DateTime>? onChanged,
  super.key,
}) extends StatelessWidget {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) => RawGlassDatePicker(
    value: value,
    today: today,
    onChanged: onChanged,
    firstDayOfWeek: DateTime.monday,
    titleBuilder: (context, title) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: Handwriting(title.text, size: 27, color: Ink.red),
    ),
    arrowBuilder: (context, arrow) => Center(
      child: CustomPaint(
        painter: _Arrow(right: arrow.pointsRight),
        size: const Size(22, 16),
      ),
    ),
    weekdayBuilder: (context, day) => Center(
      child: Handwriting(day.label[0], size: 13, color: Ink.pencil),
    ),
    dayBuilder: (context, day) => Drawing(
      on: day.selected,
      builder: (context, drawn) => CustomPaint(
        painter: _DayInk(day, drawn, isPast: day.date.isBefore(today)),
        child: SizedBox.fromSize(
          size: day.size,
          child: Center(child: Handwriting('${day.date.day}', size: 18)),
        ),
      ),
    ),
    monthYearBuilder: (context, shown) => GridView.count(
      crossAxisCount: 3,
      childAspectRatio: 1.6,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final (i, month) in _months.indexed)
          RawGlassButton(
            onPressed: () => shown.onChanged(DateTime(shown.month.year, i + 1)),
            builder: (context, details) => Center(child: details.label),
            child: Handwriting(
              month,
              size: 24,
              color: i + 1 == shown.month.month ? Ink.red : Ink.blue,
            ),
          ),
      ],
    ),
  );
}

class _DayInk(
  final GlassDatePickerDayDetails day,
  final double drawn, {
  required final bool isPast,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final seed = day.date.day * 31;
    final cell = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: 34,
      height: 32,
    );
    if (day.date.weekday > DateTime.friday) {
      canvas.drawPath(
        Ink.scribble(cell.deflate(2), seed, step: 4.5),
        Ink.pen(Ink.tape.withValues(alpha: 0.5), 3),
      );
    }
    if (isPast) {
      canvas.drawPath(
        Ink.line(
          cell.bottomLeft + const Offset(4, -5),
          cell.topRight + const Offset(-4, 5),
          seed,
        ),
        Ink.pen(Ink.pencil, 1.4),
      );
    }
    if (day.today) {
      for (final y in const [-3.0, 0.5]) {
        canvas.drawPath(
          Ink.line(
            cell.bottomLeft + Offset(6, y),
            cell.bottomRight + Offset(-6, y - 1),
            seed + y.toInt(),
          ),
          Ink.pen(Ink.blue, 1.5),
        );
      }
    }
    if (drawn > 0) {
      canvas.drawPath(
        Ink.part(Ink.loop(cell.inflate(3), seed), drawn),
        Ink.pen(Ink.red, 2.6),
      );
    }
  }

  @override
  bool shouldRepaint(_DayInk oldDelegate) =>
      day != oldDelegate.day ||
      drawn != oldDelegate.drawn ||
      isPast != oldDelegate.isPast;
}
// #enddocregion calendar

class const _Arrow({required final bool right}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (!right) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final tip = size.centerRight(Offset.zero);
    canvas
      ..drawPath(
        Ink.line(size.centerLeft(Offset.zero), tip, 3),
        Ink.pen(Ink.red),
      )
      ..drawPath(
        Ink.through([
          tip + const Offset(-8, -6),
          tip,
          tip,
          tip + const Offset(-7, 7),
        ]),
        Ink.pen(Ink.red),
      );
  }

  @override
  bool shouldRepaint(_Arrow oldDelegate) => right != oldDelegate.right;
}

// #docregion task
/// A line of a list: a marker runs under it while a finger is on it, and
/// a pen crosses it out.
class const PaperTask({
  required final String title,
  required final bool done,
  required final VoidCallback? onPressed,
  super.key,
}) extends StatelessWidget {
  static const double _size = 19;

  @override
  Widget build(BuildContext context) => RawGlassListRow(
    onPressed: onPressed,
    selected: done,
    builder: (context, details) => CustomPaint(
      painter: _Marker(details.highlight),
      child: Drawing(
        on: done,
        builder: (context, drawn) => CustomPaint(
          foregroundPainter: _Crossing(
            title.hashCode % 997,
            Handwriting.widthOf(title, _size),
            drawn,
          ),
          child: SizedBox(
            height: 40,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 34),
                child: Handwriting(title, size: _size),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Marker(final ValueListenable<double> highlight) extends CustomPainter {
  this : super(repaint: highlight);

  @override
  void paint(Canvas canvas, Size size) {
    if (highlight.value == 0) return;
    canvas.drawPath(
      Ink.line(
        Offset(8, size.height * 0.55),
        Offset(8 + (size.width - 16) * highlight.value, size.height * 0.5),
        5,
      ),
      Ink.pen(Ink.marker, size.height * 0.62)..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(_Marker oldDelegate) => highlight != oldDelegate.highlight;
}

class _Crossing(final int seed, final double width, final double drawn)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final box = Rect.fromCenter(center: Offset(14, y), width: 17, height: 17);
    canvas.drawPath(Ink.box(box, seed), Ink.pen(Ink.blue, 1.7));
    if (drawn == 0) return;
    final strokes = Path()
      ..addPath(
        Ink.through([
          box.centerLeft + const Offset(2, 0),
          box.bottomCenter + const Offset(0, -2),
          box.bottomCenter + const Offset(0, -2),
          box.topRight + const Offset(6, -6),
        ]),
        Offset.zero,
      )
      ..addPath(
        Ink.line(Offset(31, y + 3), Offset(38 + width, y - 1), seed),
        Offset.zero,
      );
    canvas.drawPath(Ink.part(strokes, drawn), Ink.pen(Ink.red, 2.4));
  }

  @override
  bool shouldRepaint(_Crossing oldDelegate) =>
      drawn != oldDelegate.drawn || width != oldDelegate.width;
}
// #enddocregion task

// #docregion tape
/// A row whose action is a strip of tape torn off beside it.
class const TapedRow({
  required final String action,
  required final VoidCallback onAction,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSwipeActions(
    trailing: [GlassSwipeAction(title: action, onPressed: onAction)],
    actionBuilder: (context, details) => CustomPaint(
      painter: const _Tape(),
      child: Center(
        child: Handwriting(details.action.title, size: 16, readsAloud: false),
      ),
    ),
    child: child,
  );
}

class const _Tape() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final teeth = height ~/ 6;
    final strip = Path()
      ..addPolygon([
        for (var i = 0; i <= teeth; i++)
          Offset(i.isEven ? 6 : 1, 4 + i * (height - 8) / teeth),
        for (var i = teeth; i >= 0; i--)
          Offset(width - (i.isEven ? 1 : 6), 4 + i * (height - 8) / teeth),
      ], true);
    canvas
      ..drawPath(strip, Paint()..color = Ink.tape.withValues(alpha: 0.85))
      ..clipPath(strip);
    final stripe = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 5;
    for (var x = -height; x < width; x += 14) {
      canvas.drawLine(Offset(x, height), Offset(x + height, 0), stripe);
    }
  }

  @override
  bool shouldRepaint(_Tape oldDelegate) => false;
}
// #enddocregion tape

// #docregion pencil
/// A slider that is a pencil: it leaves its line behind, and lifts off the
/// paper with the finger that takes it.
class const PencilSlider({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double min = 0,
  final double max = 1,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSlider(
    value: value,
    min: min,
    max: max,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    metrics: GlassSliderMetrics.ios.copyWith(
      height: 44,
      thumbSize: const Size(28, 28),
      liftedThumbSize: const Size(34, 34),
    ),
    builder: (context, details) => CustomPaint(
      painter: _Pencil(details.thumb),
      size: Size.infinite,
    ),
  );
}

class _Pencil(final MotionSelection<GlassFrame> thumb) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final tip = Offset(rect!.center.dx, size.height * 0.72);
    canvas
      ..drawPath(
        Ink.line(Offset(4, tip.dy), Offset(size.width - 4, tip.dy), 11),
        Ink.pen(Ink.pencil.withValues(alpha: 0.5), 1.2),
      )
      ..drawPath(
        Ink.scribble(
          Rect.fromLTRB(6, tip.dy - 13, tip.dx, tip.dy + 8),
          2,
          step: 4,
        ),
        Ink.pen(Ink.red, 2.2),
      );
    _body(
      canvas,
      tip + Offset(9 * lift, 7 * lift),
      0.5 + 0.1 * lift,
      shadow: true,
    );
    _body(canvas, tip - Offset(0, 7 * lift), 0.5 + 0.1 * lift);
  }

  void _body(Canvas canvas, Offset tip, double lean, {bool shadow = false}) {
    canvas
      ..save()
      ..translate(tip.dx, tip.dy)
      ..rotate(lean);
    void piece(Color color, List<Offset> corners) => canvas.drawPath(
      Path()..addPolygon(corners, true),
      Paint()
        ..color = shadow ? const Color(0x22000000) : color
        ..maskFilter = shadow
            ? const MaskFilter.blur(BlurStyle.normal, 3)
            : null,
    );
    piece(const Color(0xFFF0D3A4), const [
      Offset.zero,
      Offset(7, -17),
      Offset(-7, -17),
    ]);
    piece(Ink.red, const [Offset.zero, Offset(2.6, -6), Offset(-2.6, -6)]);
    for (final (color, left, right) in const [
      (Color(0xFFB9301B), -7.0, -2.5),
      (Ink.red, -2.5, 2.5),
      (Color(0xFFF2674F), 2.5, 7.0),
    ]) {
      piece(color, [
        Offset(left, -16),
        Offset(right, -16),
        Offset(right, -66),
        Offset(left, -66),
      ]);
    }
    piece(const Color(0xFFD9D4C6), const [
      Offset(-7, -66),
      Offset(7, -66),
      Offset(7, -73),
      Offset(-7, -73),
    ]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pencil oldDelegate) => thumb != oldDelegate.thumb;
}
// #enddocregion pencil

// #docregion tally
/// A stepper that counts as a pen does: four strokes and one across.
class const TallyStepper({
  required final int value,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final int min = 0,
  final int max = 15,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      TweenAnimationBuilder(
        tween: Tween(end: value.toDouble()),
        duration: const Duration(milliseconds: 260),
        builder: (context, count, _) => CustomPaint(
          painter: _Tally(count),
          size: Size(16.0 + 11 * value, 30),
        ),
      ),
      RawGlassStepper(
        value: value.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        onChanged: onChanged == null ? null : (to) => onChanged!(to.round()),
        semanticLabel: semanticLabel,
        metrics: GlassStepperMetrics.ios.copyWith(size: const Size(84, 40)),
        builder: (context, details) => CustomPaint(
          painter: _PenSigns(details, Directionality.of(context)),
        ),
      ),
    ],
  );
}

class const _Tally(final double count) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count; i++) {
      final group = i ~/ 5 * 56.0;
      final stroke = i % 5 == 4
          ? Ink.line(Offset(group, 25), Offset(group + 46, 6), i)
          : Ink.line(
              Offset(group + 7 + 11.0 * (i % 5), 3),
              Offset(group + 5 + 11.0 * (i % 5), 28),
              i,
            );
      canvas.drawPath(
        Ink.part(stroke, (count - i).clamp(0, 1)),
        Ink.pen(Ink.blue, 2.4),
      );
    }
  }

  @override
  bool shouldRepaint(_Tally oldDelegate) => count != oldDelegate.count;
}

class _PenSigns(
  final GlassStepperDetails details,
  final TextDirection direction,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (final half in GlassStepperHalf.values) {
      final plus = half == GlassStepperHalf.increment;
      final at = half.rectIn(Offset.zero & size, direction).center;
      final ring = Rect.fromCenter(center: at, width: 32, height: 31);
      if (details.pressed == half) {
        canvas.drawPath(
          Ink.scribble(ring.deflate(5), 4, step: 4),
          Ink.pen(Ink.marker, 5),
        );
      }
      final pen = Ink.pen(
        (plus ? details.canIncrement : details.canDecrement)
            ? Ink.red
            : Ink.pencil,
        2.2,
      );
      canvas
        ..drawPath(Ink.loop(ring, plus ? 8 : 21), pen)
        ..drawPath(
          Ink.line(at.translate(-7, 0), at.translate(7, -1), 6),
          pen,
        );
      if (plus) {
        canvas.drawPath(
          Ink.line(at.translate(0, -7), at.translate(-1, 7), 7),
          pen,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PenSigns oldDelegate) => true;
}
// #enddocregion tally

// #docregion selector
/// Words in a row, and a pen ring around the picked one.
class const RingSelector({
  required final List<String> items,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: items.length,
    selectedIndex: selected,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    itemLabels: items,
    layout: const SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: 44, inset: 2, padding: 14),
    ),
    itemBuilder: (context, item) => Handwriting(items[item.index], size: 20),
    builder: (context, details) => details.items(
      lens: CustomPaint(painter: _Ring(details.lens), size: Size.infinite),
    ),
  );
}

class _Ring(final MotionSelection<GlassFrame> lens) extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift, :opacity) = lens.value;
    if (rect == null || opacity == 0) return;
    canvas.drawPath(
      Ink.loop(rect.deflate(3), 17),
      Ink.pen(Ink.red, 2.6 + lift),
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) => lens != oldDelegate.lens;
}
// #enddocregion selector

// #docregion switch
/// An oval someone colors in.
class const ScribbleSwitch({
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSwitch(
    value: value,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    metrics: const GlassSwitchMetrics(
      trackSize: Size(78, 38),
      inset: 5,
      thumbSize: Size(28, 28),
      liftedThumbSize: Size(36, 36),
    ),
    builder: (context, details) => CustomPaint(painter: _Oval(details)),
  );
}

class _Oval(final GlassSwitchDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.thumb, details.progress]));

  @override
  void paint(Canvas canvas, Size size) {
    final knob = Ink.loop(details.thumb.value.rect!, 9);
    canvas
      ..drawPath(
        Ink.part(
          Ink.scribble(
            Rect.fromLTRB(9, 7, size.width - 9, size.height - 7),
            3,
          ),
          details.progress.value.clamp(0.0, 1.0),
        ),
        Ink.pen(Ink.tape, 4),
      )
      ..drawPath(Ink.loop(Offset.zero & size, 5), Ink.pen(Ink.blue, 2))
      ..drawPath(knob, Paint()..color = Ink.paper)
      ..drawPath(knob, Ink.pen(Ink.blue, 2.4));
  }

  @override
  bool shouldRepaint(_Oval oldDelegate) => details != oldDelegate.details;
}
// #enddocregion switch
