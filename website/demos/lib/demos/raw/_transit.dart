import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The two colors, the one weight and the one gesture of a night bus
/// company: whatever a finger holds leans.
abstract final class Transit {
  static const black = Color(0xFF0A0A0A);
  static const yellow = Color(0xFFFFD400);
  static const white = Color(0xFFF6F3E9);

  static TextStyle type(double size, [Color color = yellow]) => TextStyle(
    color: color,
    fontSize: size,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.035 * size,
    height: 1,
  );

  static Path leaning(Rect rect, double lean) {
    final dx = Offset(rect.height * lean * 0.18, 0);
    return Path()..addPolygon([
      rect.topLeft + dx,
      rect.topRight + dx,
      rect.bottomRight - dx,
      rect.bottomLeft - dx,
    ], true);
  }

  static final frame = Paint()
    ..color = yellow
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  static Paint fill(Color color) => Paint()..color = color;
}

// #docregion selector
class const TransitSelector({
  required final List<String> items,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 48,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: items.length,
    selectedIndex: selected,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    itemLabels: items,
    layout: SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: height, inset: 0, padding: 16),
    ),
    itemBuilder: (context, item) => Text(
      items[item.index].toUpperCase(),
      style: Transit.type(
        height * 0.33,
        item.states.contains(WidgetState.selected)
            ? Transit.black
            : Transit.yellow,
      ),
    ),
    builder: (context, details) => DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Transit.yellow, width: 3),
      ),
      child: details.items(
        lens: CustomPaint(painter: _Block(details.lens), size: Size.infinite),
      ),
    ),
  );
}

class _Block(final MotionSelection<GlassFrame> lens) extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift, :opacity) = lens.value;
    if (rect == null || opacity == 0) return;
    final block = Rect.fromCenter(
      center: rect.center,
      width: rect.width - 20 * lift,
      height: size.height + 10 * lift,
    );
    canvas.drawPath(
      Transit.leaning(block, lift),
      Transit.fill(Transit.yellow),
    );
  }

  @override
  bool shouldRepaint(_Block oldDelegate) => lens != oldDelegate.lens;
}
// #enddocregion selector

// #docregion line
/// A slider that is the map of a bus line: the thumb is the bus, the ticks
/// are its stops.
class const LineMap({
  required final List<String> stops,
  required final int stop,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  static const double _names = 92;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _names, right: 32),
    child: RawGlassSlider(
      value: stop.toDouble(),
      max: stops.length - 1,
      ticks: stops.length,
      onChanged: onChanged == null ? null : (at) => onChanged!(at.round()),
      semanticLabel: semanticLabel,
      semanticFormatterCallback: (at) => stops[at.round()],
      metrics: GlassSliderMetrics.ios.copyWith(
        height: 40,
        thumbSize: const Size(46, 26),
        liftedThumbSize: const Size(62, 36),
        tickOffset: 0,
      ),
      builder: (context, details) => CustomPaint(
        painter: _LinePainter(stops, details.ticks, details.thumb),
        size: Size.infinite,
      ),
    ),
  );
}

class _LinePainter(
  final List<String> stops,
  final List<Offset> ticks,
  final MotionSelection<GlassFrame> thumb,
) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final bus = rect!.center.dx;
    final y = size.height / 2;
    canvas
      ..drawRect(
        Rect.fromLTRB(ticks.first.dx, y - 5, ticks.last.dx, y + 5),
        Transit.frame,
      )
      ..drawRect(
        Rect.fromLTRB(ticks.first.dx, y - 5, bus, y + 5),
        Transit.fill(Transit.yellow),
      );
    final apart = ticks[1].dx - ticks[0].dx;
    for (final (i, tick) in ticks.indexed) {
      final here = (tick.dx - bus).abs() < apart / 2;
      final square = Rect.fromCenter(center: tick, width: 17, height: 17);
      canvas
        ..drawRect(square, Transit.fill(Transit.black))
        ..drawRect(square, Transit.frame);
      _name(canvas, stops[i], tick.translate(0, -26 - 6 * lift), here: here);
    }
    _bus(canvas, rect, lift);
  }

  void _name(Canvas canvas, String name, Offset at, {required bool here}) {
    final text = TextPainter(
      text: TextSpan(
        text: name.toUpperCase(),
        style: Transit.type(
          here ? 17 : 13,
          here ? Transit.black : Transit.yellow,
        ).copyWith(fontFamily: 'Inter'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(-math.pi / 4);
    if (here) {
      canvas.drawRect(
        Rect.fromLTRB(-6, -13, text.width + 8, 12),
        Transit.fill(Transit.yellow),
      );
    }
    text
      ..paint(canvas, Offset(0, -text.height / 2))
      ..dispose();
    canvas.restore();
  }

  void _bus(Canvas canvas, Rect body, double lift) {
    final Rect(:width, :height) = body;
    canvas
      ..drawPath(
        Transit.leaning(body.inflate(4), lift),
        Transit.fill(Transit.black),
      )
      ..drawPath(Transit.leaning(body, lift), Transit.fill(Transit.white));
    for (final (from, to) in const [(0.1, 0.34), (0.4, 0.64), (0.72, 1.0)]) {
      final window = Rect.fromLTRB(
        body.left + width * from,
        body.top + height * 0.2,
        body.left + width * to,
        body.top + height * 0.58,
      );
      canvas.drawPath(
        Transit.leaning(window, lift),
        Transit.fill(Transit.black),
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      stops != oldDelegate.stops || thumb != oldDelegate.thumb;
}
// #enddocregion line

// #docregion slider
/// A bar of hazard stripes up to a block that carries the value.
class const TransitSlider({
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
      thumbSize: const Size(26, 44),
      liftedThumbSize: const Size(32, 54),
    ),
    builder: (context, details) => CustomPaint(
      painter: _Hazard(details.thumb),
      size: Size.infinite,
    ),
  );
}

class _Hazard(final MotionSelection<GlassFrame> thumb) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final bar = Rect.fromLTRB(1.5, 11, size.width - 1.5, size.height - 11);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(bar.left, bar.top, rect!.center.dx, bar.bottom));
    for (var x = -bar.height; x < size.width; x += 18) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, bar.bottom),
          Offset(x + bar.height, bar.top),
          Offset(x + bar.height + 9, bar.top),
          Offset(x + 9, bar.bottom),
        ], true),
        Transit.fill(Transit.yellow),
      );
    }
    canvas
      ..restore()
      ..drawRect(bar, Transit.frame)
      ..drawPath(
        Transit.leaning(rect.inflate(5), lift * 1.6),
        Transit.fill(Transit.black),
      )
      ..drawPath(
        Transit.leaning(rect, lift * 1.6),
        Transit.fill(Transit.yellow),
      );
  }

  @override
  bool shouldRepaint(_Hazard oldDelegate) => thumb != oldDelegate.thumb;
}
// #enddocregion slider

// #docregion switch
class const TransitSwitch({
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
      trackSize: Size(100, 48),
      inset: 8,
      thumbSize: Size(36, 32),
      liftedThumbSize: Size(44, 40),
    ),
    builder: (context, details) => CustomPaint(painter: _Lever(details)),
  );
}

class _Lever(final GlassSwitchDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.thumb, details.progress]));

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final on = details.progress.value.clamp(0.0, 1.0);
    final GlassFrame(:rect, :lift) = details.thumb.value;
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width * on, size.height),
        Transit.fill(Transit.yellow),
      )
      ..drawRect(box.deflate(1.5), Transit.frame)
      ..drawPath(
        Transit.leaning(rect!, lift),
        Transit.fill(on > 0.5 ? Transit.black : Transit.yellow),
      );
    final word = TextPainter(
      text: TextSpan(
        text: on > 0.5 ? 'YES' : 'NO',
        style: Transit.type(
          19,
          on > 0.5 ? Transit.black : Transit.yellow,
        ).copyWith(fontFamily: 'Inter'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final free = on > 0.5
        ? Rect.fromLTRB(0, 0, rect.left, size.height)
        : Rect.fromLTRB(rect.right, 0, size.width, size.height);
    word
      ..paint(
        canvas,
        free.center - Offset(word.width / 2, word.height / 2),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(_Lever oldDelegate) => details != oldDelegate.details;
}
// #enddocregion switch

// #docregion stepper
class const TransitStepper({
  required final int value,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final int min = 1,
  final int max = 9,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassStepper(
    value: value.toDouble(),
    min: min.toDouble(),
    max: max.toDouble(),
    onChanged: onChanged == null ? null : (to) => onChanged!(to.round()),
    semanticLabel: semanticLabel,
    metrics: GlassStepperMetrics.ios.copyWith(size: const Size(96, 48)),
    builder: (context, details) => CustomPaint(
      painter: _Signs(details, Directionality.of(context)),
    ),
  );
}

class _Signs(final GlassStepperDetails details, final TextDirection direction)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(1.5);
    for (final half in GlassStepperHalf.values) {
      final square = half.rectIn(box, direction);
      final plus = half == GlassStepperHalf.increment;
      final held = details.pressed == half;
      final open = plus ? details.canIncrement : details.canDecrement;
      final ink = Transit.fill(held ? Transit.black : Transit.yellow);
      if (held) canvas.drawRect(square, Transit.fill(Transit.yellow));
      canvas.drawRect(square, Transit.frame);
      final arm = open ? 22.0 : 8.0;
      canvas.drawRect(
        Rect.fromCenter(center: square.center, width: arm, height: 6),
        ink,
      );
      if (plus) {
        canvas.drawRect(
          Rect.fromCenter(center: square.center, width: 6, height: arm),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Signs oldDelegate) => true;
}
// #enddocregion stepper

// #docregion button
class const TransitButton({
  required final String label,
  required final VoidCallback? onPressed,
  super.key,
}) extends StatelessWidget {
  static const _drop = Offset(7, 7);

  @override
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: onPressed,
    child: Text(label.toUpperCase(), style: Transit.type(26, Transit.black)),
    builder: (context, details) {
      final down = details.states.contains(WidgetState.pressed);
      return Transform.translate(
        offset: down ? _drop : Offset.zero,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Transit.yellow,
            boxShadow: [
              if (!down) const BoxShadow(color: Transit.white, offset: _drop),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [details.label, const _Arrow()],
            ),
          ),
        ),
      );
    },
  );
}
// #enddocregion button

class const _Arrow() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const CustomPaint(
    painter: _ArrowPainter(),
    size: Size(34, 26),
  );
}

class const _ArrowPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final mid = height / 2;
    canvas.drawPath(
      Path()..addPolygon([
        Offset(0, mid - 3.5),
        Offset(width - 14, mid - 3.5),
        Offset(width - 14 - mid + 3.5, 0),
        Offset(width - mid, 0),
        Offset(width, mid),
        Offset(width - mid, height),
        Offset(width - 14 - mid + 3.5, height),
        Offset(width - 14, mid + 3.5),
        Offset(0, mid + 3.5),
      ], true),
      Transit.fill(Transit.black),
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => false;
}

// #docregion blind
/// Departures on a roll blind, the kind a driver winds by hand.
class const RollBlind({
  required final List<(String, String)> rows,
  required final int value,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  static const _cylinder = GlassPickerCylinder(height: 132, row: 58);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _cylinder.height,
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: Transit.yellow, width: 3),
        ),
      ),
      child: RawGlassWheel(
        count: rows.length,
        value: value,
        onChanged: onChanged,
        cylinder: _cylinder,
        overAndUnderCenterOpacity: 0.45,
        semanticLabel: semanticLabel,
        rowLabel: (row) => '${rows[row].$1} ${rows[row].$2}',
        rowBuilder: (context, row) => Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(rows[row].$1, style: Transit.type(56, Transit.white)),
            const Spacer(),
            Text(rows[row].$2.toUpperCase(), style: Transit.type(20)),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion blind

/// Amber lamps five by seven a letter, as on the front of a bus.
class const LampSign(final String text, {final double pitch = 5, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    child: CustomPaint(
      painter: _LampPainter(text.toUpperCase(), pitch),
      size: Size(double.infinity, pitch * 9),
    ),
  );
}

class const _LampPainter(final String text, final double pitch)
    extends CustomPainter {
  static const _letters = {
    '0': '3E4141413E',
    '1': '427F40',
    '2': '6251494946',
    '3': '2241494936',
    '4': '1814127F10',
    '5': '2745454539',
    '6': '3C4A494930',
    '7': '0171090503',
    '8': '3649494936',
    '9': '064949291E',
    'A': '7E1111117E',
    'B': '7F49494936',
    'C': '3E41414122',
    'D': '7F4141413E',
    'E': '7F49494941',
    'F': '7F09090901',
    'G': '3E4149497A',
    'H': '7F0808087F',
    'I': '417F41',
    'J': '2040413F01',
    'K': '7F08142241',
    'L': '7F40404040',
    'M': '7F020C027F',
    'N': '7F0408107F',
    'O': '3E4141413E',
    'P': '7F09090906',
    'Q': '3E4151215E',
    'R': '7F09192946',
    'S': '4649494931',
    'T': '01017F0101',
    'U': '3F4040403F',
    'V': '1F2040201F',
    'W': '3F4038403F',
    'X': '6314081463',
    'Y': '0708700807',
    'Z': '6151494543',
    ' ': '0000',
    ':': '36',
    '.': '60',
    '-': '080808',
    '>': '7F3E1C08',
    '+': '08083E0808',
    '!': '5F',
  };

  @override
  void paint(Canvas canvas, Size size) {
    final columns = [
      for (final letter in text.split(''))
        for (final code in [_letters[letter] ?? '0000', '00'])
          for (var i = 0; i < code.length; i += 2)
            int.parse(code.substring(i, i + 2), radix: 16),
    ];
    final across = size.width ~/ pitch;
    final from = (across - columns.length) ~/ 2;
    final lit = Transit.fill(const Color(0xFFFFB000));
    final glow = Paint()
      ..color = const Color(0x66FF8A00)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, pitch * 0.5);
    final off = Transit.fill(const Color(0xFF262013));
    for (var x = 0; x < across; x++) {
      for (var y = 0; y < 9; y++) {
        final column = x - from;
        final on =
            column >= 0 &&
            column < columns.length &&
            y > 0 &&
            columns[column] >> (y - 1) & 1 == 1;
        final at = Offset((x + 0.5) * pitch, (y + 0.5) * pitch);
        if (on) canvas.drawCircle(at, pitch * 0.6, glow);
        canvas.drawCircle(at, pitch * 0.38, on ? lit : off);
      }
    }
  }

  @override
  bool shouldRepaint(_LampPainter oldDelegate) =>
      text != oldDelegate.text || pitch != oldDelegate.pitch;
}
