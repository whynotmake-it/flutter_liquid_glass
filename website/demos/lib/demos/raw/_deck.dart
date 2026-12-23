import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// Orange plastic, cream keys and lamps behind smoked glass, lit from above.
abstract final class Deck {
  static const shell = Color(0xFFF0592B);
  static const cream = Color(0xFFF6EDDA);
  static const dark = Color(0xFF1D1917);
  static const lamp = Color(0xFFFF4A2E);

  static TextStyle print(double size, [Color color = cream]) => TextStyle(
    color: color,
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: size * 0.12,
    height: 1,
  );

  static Paint fill(Color color) => Paint()..color = color;

  static Paint shaded(Rect rect, List<Color> colors, {bool across = false}) =>
      Paint()
        ..shader = LinearGradient(
          begin: across ? Alignment.centerLeft : Alignment.topCenter,
          end: across ? Alignment.centerRight : Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect);

  static Paint blurred(Color color, double sigma) => Paint()
    ..color = color
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

  static void words(Canvas canvas, String text, TextStyle style, Offset at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontFamily: 'Inter').merge(style),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, at - Offset(painter.width / 2, painter.height / 2))
      ..dispose();
  }

  /// A lamp behind a round window, as bright as [on].
  static void bulb(Canvas canvas, Offset at, double radius, double on) {
    if (on > 0) {
      canvas.drawCircle(
        at,
        radius * 2.4,
        blurred(lamp.withValues(alpha: 0.8 * on), radius),
      );
    }
    canvas
      ..drawCircle(
        at,
        radius,
        fill(Color.lerp(const Color(0xFF5A1A10), lamp, on)!),
      )
      ..drawCircle(
        at - Offset(radius * 0.3, radius * 0.35),
        radius * 0.3,
        fill(const Color(0xFFFFFFFF).withValues(alpha: 0.25 + 0.6 * on)),
      );
  }
}

/// What a key says and shows.
typedef DeckKey = ({String label, IconData? icon});

// #docregion keys
/// Piano keys of a tape deck, one held down at a time. There is no lens to
/// see: a key sinks by how much of the lens is over it, so a finger that
/// slides along the row plays them.
class const DeckKeys({
  required final List<DeckKey> keys,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 72,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: keys.length,
    selectedIndex: selected,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    itemLabels: [for (final key in keys) key.label],
    layout: SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: height, inset: 0, padding: 20),
    ),
    itemBuilder: (context, item) => const SizedBox.shrink(),
    builder: (context, details) => CustomPaint(
      painter: _KeysPainter(keys, details.lens, Directionality.of(context)),
      child: details.items(),
    ),
  );
}

class _KeysPainter(
  final List<DeckKey> keys,
  final MotionSelection<GlassFrame> lens,
  final TextDirection direction,
) extends CustomPainter {
  this : super(repaint: lens);

  static const _travel = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final over = lens.value.rect?.center.dx ?? 0;
    final width = size.width / keys.length;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(4),
        const Radius.circular(9),
      ),
      Deck.fill(Deck.dark),
    );
    for (final (i, key) in keys.indexed) {
      final at = direction == TextDirection.ltr ? i : keys.length - 1 - i;
      final down = (1 - ((at + 0.5) * width - over).abs() / width).clamp(
        0.0,
        1.0,
      );
      _key(
        canvas,
        Rect.fromLTWH(at * width + 1.5, 0, width - 3, size.height),
        key,
        down,
      );
    }
  }

  void _key(Canvas canvas, Rect slot, DeckKey key, double down) {
    final top = slot.top + _travel * down;
    final face = Rect.fromLTRB(slot.left, top, slot.right, slot.bottom - 14);
    final front = Rect.fromLTRB(
      slot.left,
      face.bottom - 3,
      slot.right,
      slot.bottom,
    );
    final shade = Color.lerp(Deck.cream, const Color(0xFFD9CDB4), down)!;
    canvas
      ..drawRRect(
        RRect.fromRectAndCorners(
          front,
          bottomLeft: const Radius.circular(5),
          bottomRight: const Radius.circular(5),
        ),
        Deck.shaded(front, const [Color(0xFFC9BC9F), Color(0xFF97896B)]),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(face, const Radius.circular(5)),
        Deck.shaded(face, [shade, Color.lerp(shade, Deck.dark, 0.07)!]),
      )
      ..drawRect(
        Rect.fromLTWH(face.left + 5, face.top + 1.5, face.width - 10, 1.5),
        Deck.fill(const Color(0xCCFFFFFF)),
      );
    final icon = key.icon;
    if (icon != null) {
      Deck.words(
        canvas,
        String.fromCharCode(icon.codePoint),
        TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 21,
          color: Deck.dark,
        ),
        face.center - const Offset(0, 2),
      );
    } else {
      Deck.words(
        canvas,
        key.label.toUpperCase(),
        Deck.print(12, Deck.dark),
        face.center,
      );
    }
    Deck.bulb(canvas, face.topCenter + const Offset(0, 10), 2.6, down);
  }

  @override
  bool shouldRepaint(_KeysPainter oldDelegate) =>
      keys != oldDelegate.keys || lens != oldDelegate.lens;
}
// #enddocregion keys

// #docregion fader
/// A mixer's fader. It lies on its side as a slider does; a `RotatedBox`
/// stands it up, and its drag with it.
class const Fader({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double min = 0,
  final double max = 1,
  final Color color = Deck.lamp,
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
      trackHeight: 6,
      thumbSize: const Size(28, 38),
      liftedThumbSize: const Size(31, 42),
    ),
    builder: (context, details) => CustomPaint(
      painter: _FaderPainter(details.thumb, color),
      size: Size.infinite,
    ),
  );
}

class _FaderPainter(final MotionSelection<GlassFrame> thumb, final Color color)
    extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final cap = rect!;
    final y = size.height / 2;
    for (var i = 0; i <= 10; i++) {
      final x = 14 + i * (size.width - 28) / 10;
      final reach = i % 5 == 0 ? 17.0 : 12.0;
      canvas.drawLine(
        Offset(x, y - reach),
        Offset(x, y + reach),
        Deck.fill(Deck.dark.withValues(alpha: 0.45))..strokeWidth = 1.5,
      );
    }
    final slot = RRect.fromLTRBR(
      2,
      y - 4,
      size.width - 2,
      y + 4,
      const Radius.circular(4),
    );
    canvas
      ..drawRRect(slot, Deck.fill(Deck.dark))
      ..drawRRect(
        RRect.fromLTRBR(
          5,
          y - 1.5,
          cap.center.dx,
          y + 1.5,
          const Radius.circular(2),
        ),
        Deck.fill(color),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          cap.inflate(1 + 3 * lift),
          const Radius.circular(6),
        ),
        Deck.blurred(const Color(0x99000000), 3 + 5 * lift),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(cap, const Radius.circular(4)),
        Deck.shaded(
          cap,
          const [
            Color(0xFFB9AD92),
            Deck.cream,
            Color(0xFFD8CCB2),
            Deck.cream,
            Color(0xFFA2957A),
          ],
          across: true,
        ),
      );
    for (final x in const [-8.0, -4.5, 4.5, 8.0]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: cap.center.translate(x, 0),
          width: 1,
          height: cap.height - 6,
        ),
        Deck.fill(const Color(0x55000000)),
      );
    }
    canvas.drawRect(
      Rect.fromCenter(center: cap.center, width: 2.5, height: cap.height),
      Deck.fill(color),
    );
  }

  @override
  bool shouldRepaint(_FaderPainter oldDelegate) =>
      thumb != oldDelegate.thumb || color != oldDelegate.color;
}
// #enddocregion fader

// #docregion toggle
/// A metal toggle: the lever's tip goes where the switch's thumb would.
class const ToggleLever({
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
      trackSize: Size(92, 44),
      inset: 8,
      thumbSize: Size(22, 22),
      liftedThumbSize: Size(26, 26),
    ),
    builder: (context, details) => CustomPaint(painter: _LeverPainter(details)),
  );
}

class _LeverPainter(final GlassSwitchDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.thumb, details.progress]));

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = details.thumb.value;
    final middle = size.center(Offset.zero);
    final tip = rect!.center;
    final radius = rect.height / 2;
    canvas
      ..drawCircle(middle, 17, Deck.blurred(const Color(0x66000000), 4))
      ..drawCircle(
        middle,
        16,
        Deck.shaded(
          Rect.fromCircle(center: middle, radius: 16),
          const [Color(0xFFEFEBE3), Color(0xFF8E887C)],
        ),
      )
      ..drawCircle(middle, 9, Deck.fill(Deck.dark))
      ..drawCircle(
        tip + Offset(0, 7 + 5 * lift),
        radius * 0.9,
        Deck.blurred(const Color(0x73000000), 5),
      );
    final along = (tip - middle) / (tip - middle).distance.clamp(1, 100);
    final side = Offset(-along.dy, along.dx);
    final lever = Path()
      ..addPolygon([
        middle + side * 5,
        tip + side * radius * 0.86,
        tip - side * radius * 0.86,
        middle - side * 5,
      ], true);
    canvas
      ..drawPath(
        lever,
        Deck.shaded(lever.getBounds().inflate(2), const [
          Color(0xFFFFFFFF),
          Color(0xFFB7B1A5),
          Color(0xFF6E695F),
        ]),
      )
      ..drawCircle(
        tip,
        radius,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.5),
            radius: 0.95,
            colors: [Color(0xFFFFFFFF), Color(0xFFC9C3B7), Color(0xFF7B766B)],
          ).createShader(rect),
      );
    Deck.bulb(
      canvas,
      Offset(size.width + 14, middle.dy),
      5,
      details.progress.value.clamp(0.0, 1.0),
    );
  }

  @override
  bool shouldRepaint(_LeverPainter oldDelegate) =>
      details != oldDelegate.details;
}
// #enddocregion toggle

// #docregion knob
/// A slider does not have to be a line. Without a thumb the whole box takes
/// the drag, and the fill says how far to turn.
class const Knob({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double size = 76,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    child: RawGlassSlider(
      value: value,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      showsThumb: false,
      metrics: GlassSliderMetrics.ios.copyWith(height: size),
      builder: (context, details) => CustomPaint(
        painter: _KnobPainter(details.fill, details.track),
        size: Size.infinite,
      ),
    ),
  );
}

class _KnobPainter(
  final MotionSelection<GlassFrame> fill,
  final MotionSelection<GlassFrame> track,
) extends CustomPainter {
  this : super(repaint: Listenable.merge([fill, track]));

  static const _sweep = 1.5 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final turned = (fill.value.rect!.width / track.value.rect!.width).clamp(
      0.0,
      1.0,
    );
    final middle = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 11;
    canvas
      ..translate(middle.dx, middle.dy)
      ..save()
      ..rotate(0.75 * math.pi);
    for (var i = 0; i <= 14; i++) {
      final lit = i / 14 <= turned + 0.001;
      canvas
        ..drawLine(
          Offset(radius + 4, 0),
          Offset(radius + 10, 0),
          Deck.fill(lit ? Deck.cream : const Color(0x55000000))
            ..strokeWidth = 2.5,
        )
        ..rotate(_sweep / 14);
    }
    final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..restore()
      ..drawCircle(
        const Offset(0, 7),
        radius,
        Deck.blurred(const Color(0x80000000), 6),
      )
      ..drawCircle(
        Offset.zero,
        radius,
        Deck.shaded(disc, const [Color(0xFF4A4340), Color(0xFF120F0E)]),
      )
      ..drawCircle(
        Offset.zero,
        radius - 6,
        Deck.shaded(disc, const [Color(0xFF231F1D), Color(0xFF3A3431)]),
      )
      ..rotate(0.75 * math.pi + _sweep * turned)
      ..drawRRect(
        RRect.fromLTRBR(
          radius - 17,
          -2,
          radius - 3,
          2,
          const Radius.circular(2),
        ),
        Deck.fill(Deck.lamp),
      );
  }

  @override
  bool shouldRepaint(_KnobPainter oldDelegate) => fill != oldDelegate.fill;
}
// #enddocregion knob

// #docregion thumbwheel
/// A ridged wheel set into the case, numbers engraved on it.
class const ThumbWheel({
  required final int value,
  required final int first,
  required final int count,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  static const _cylinder = GlassPickerCylinder(height: 92, row: 34);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 84,
    height: _cylinder.height,
    child: ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(8)),
      child: CustomPaint(
        painter: const _Barrel(),
        foregroundPainter: const _Barrel(shade: true),
        child: RawGlassWheel(
          count: count,
          value: value - first,
          onChanged: onChanged == null
              ? null
              : (row) => onChanged!(first + row),
          cylinder: _cylinder,
          semanticLabel: semanticLabel,
          rowLabel: (row) => '${first + row}',
          rowBuilder: (context, row) => DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(0xFF55504C)),
                bottom: BorderSide(width: 3),
              ),
            ),
            child: Center(child: Text('${first + row}', style: Deck.print(19))),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion thumbwheel

class const _Barrel({final bool shade = false}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      shade
          ? Deck.shaded(box, const [
              Color(0xE6000000),
              Color(0x00000000),
              Color(0x00000000),
              Color(0xE6000000),
            ])
          : Deck.fill(const Color(0xFF2B2624)),
    );
  }

  @override
  bool shouldRepaint(_Barrel oldDelegate) => shade != oldDelegate.shade;
}

// #docregion pad
/// A rubber pad that stays lit while it is on.
class const Pad({
  required final bool on,
  required final VoidCallback? onPressed,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: onPressed,
    isSelected: on,
    semanticLabel: semanticLabel,
    builder: (context, details) => CustomPaint(
      painter: _PadPainter(
        down: details.states.contains(WidgetState.pressed),
        on: details.states.contains(WidgetState.selected),
      ),
      size: const Size(double.infinity, 46),
    ),
    child: const SizedBox.shrink(),
  );
}

class const _PadPainter({required final bool down, required final bool on})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cap = (Offset.zero & size).deflate(down ? 2.5 : 1);
    final shape = RRect.fromRectAndRadius(cap, const Radius.circular(8));
    if (on) canvas.drawRRect(shape, Deck.blurred(Deck.lamp, 7));
    canvas
      ..drawRRect(
        shape.shift(Offset(0, down ? 0 : 3)),
        Deck.fill(on ? const Color(0xFF9A2413) : const Color(0xFF8E8066)),
      )
      ..drawRRect(
        shape,
        Deck.shaded(
          cap,
          on
              ? const [Color(0xFFFF8A66), Deck.lamp]
              : const [Deck.cream, Color(0xFFD9CDB4)],
        ),
      );
  }

  @override
  bool shouldRepaint(_PadPainter oldDelegate) =>
      down != oldDelegate.down || on != oldDelegate.on;
}
// #enddocregion pad

// #docregion caps
/// Two round caps, minus and plus, that sink under a finger.
class const CapStepper({
  required final int value,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final int min = 0,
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
    metrics: GlassStepperMetrics.ios.copyWith(size: const Size(100, 48)),
    builder: (context, details) =>
        CustomPaint(painter: _Caps(details, Directionality.of(context))),
  );
}

class _Caps(final GlassStepperDetails details, final TextDirection direction)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (final half in GlassStepperHalf.values) {
      final plus = half == GlassStepperHalf.increment;
      final down = details.pressed == half ? 4.0 : 0.0;
      final open = plus ? details.canIncrement : details.canDecrement;
      final base = half.rectIn(Offset.zero & size, direction).center;
      final cap = Rect.fromCircle(
        center: base.translate(0, down - 2),
        radius: 19,
      );
      canvas
        ..drawCircle(
          base.translate(0, 5),
          20,
          Deck.blurred(const Color(0x66000000), 4),
        )
        ..drawCircle(
          base.translate(0, 3),
          19,
          Deck.fill(const Color(0xFF97896B)),
        )
        ..drawOval(
          cap,
          Deck.shaded(cap, const [Deck.cream, Color(0xFFDDD1B8)]),
        );
      final ink = Deck.fill(Deck.dark.withValues(alpha: open ? 1 : 0.25));
      canvas.drawRect(
        Rect.fromCenter(center: cap.center, width: 14, height: 3),
        ink,
      );
      if (plus) {
        canvas.drawRect(
          Rect.fromCenter(center: cap.center, width: 3, height: 14),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Caps oldDelegate) => true;
}
// #enddocregion caps

/// Digits of seven lit bars behind smoked glass.
class const LampDigits(
  final String digits, {
  final double height = 60,
  final String? semanticLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel ?? digits,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF17100E),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(color: Color(0x40FFFFFF), offset: Offset(0, 1.5)),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: height * 0.24,
          vertical: height * 0.18,
        ),
        child: CustomPaint(
          painter: _Bars(digits),
          size: Size(digits.length * height * 0.66, height),
        ),
      ),
    ),
  );
}

class const _Bars(final String digits) extends CustomPainter {
  static const _lit = {
    '0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', //
    '5': 'afgcd', '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg',
  };

  @override
  void paint(Canvas canvas, Size size) {
    final height = size.height;
    final step = size.width / digits.length;
    final width = step * 0.72;
    final thick = height * 0.115;
    canvas.transform(Matrix4.skewX(-0.1).storage);
    for (final (i, digit) in digits.split('').indexed) {
      final left = i * step + height * 0.12;
      Path bar(Offset from, Offset to) {
        final along = (to - from) / (to - from).distance;
        final side = Offset(-along.dy, along.dx) * thick / 2;
        final gap = along * 1.2;
        final nib = along * thick / 2;
        return Path()..addPolygon([
          from + gap,
          from + gap + nib + side,
          to - gap - nib + side,
          to - gap,
          to - gap - nib - side,
          from + gap + nib - side,
        ], true);
      }

      final corners = [
        for (final y in [thick / 2, height / 2, height - thick / 2])
          for (final x in [left, left + width]) Offset(x, y),
      ];
      final bars = {
        'a': bar(corners[0], corners[1]),
        'b': bar(corners[1], corners[3]),
        'c': bar(corners[3], corners[5]),
        'd': bar(corners[4], corners[5]),
        'e': bar(corners[2], corners[4]),
        'f': bar(corners[0], corners[2]),
        'g': bar(corners[2], corners[3]),
      };
      for (final MapEntry(key: name, value: path) in bars.entries) {
        final on = (_lit[digit] ?? '').contains(name);
        if (on) {
          canvas.drawPath(
            path,
            Deck.blurred(const Color(0xB3FF3B1F), thick * 0.7),
          );
        }
        canvas.drawPath(
          path,
          Deck.fill(on ? const Color(0xFFFF6B4A) : const Color(0xFF2C1814)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Bars oldDelegate) => digits != oldDelegate.digits;
}

/// Two reels and the tape between them, [turned] in thirds of a turn.
class const Reels({
  required final Animation<double> turned,
  required final double left,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ReelsPainter(turned, left),
    size: Size.infinite,
  );
}

class _ReelsPainter(final Animation<double> turned, final double left)
    extends CustomPainter {
  this : super(repaint: turned);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(14)),
        Deck.shaded(box, const [Color(0xFF2B2522), Color(0xFF14100F)]),
      )
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(14)));
    final y = size.height * 0.47;
    final hubs = [Offset(size.width * 0.26, y), Offset(size.width * 0.74, y)];
    final radii = [34 + 24 * left, 34 + 24 * (1 - left)];
    final tape = Deck.fill(const Color(0xFF6B3A24))..strokeWidth = 2;
    final foot = size.height - 13;
    canvas
      ..drawLine(hubs[0].translate(-radii[0], 0), Offset(24, foot), tape)
      ..drawLine(Offset(24, foot), Offset(size.width - 24, foot), tape)
      ..drawLine(
        hubs[1].translate(radii[1], 0),
        Offset(size.width - 24, foot),
        tape,
      );
    for (final x in [24.0, size.width - 24]) {
      canvas.drawCircle(Offset(x, foot - 1), 6, Deck.fill(Deck.cream));
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, foot - 5),
          width: 58,
          height: 20,
        ),
        const Radius.circular(4),
      ),
      Deck.shaded(box, const [Color(0xFFB7B1A5), Color(0xFF6E695F)]),
    );
    for (final (i, hub) in hubs.indexed) {
      _reel(canvas, hub, radii[i], (turned.value + i * 0.4) * 2 * math.pi / 3);
    }
    canvas.drawPath(
      Path()..addPolygon([
        Offset(size.width * 0.16, 0),
        Offset(size.width * 0.42, 0),
        Offset(size.width * 0.2, size.height),
        Offset(-size.width * 0.06, size.height),
      ], true),
      Deck.fill(const Color(0x12FFFFFF)),
    );
  }

  void _reel(Canvas canvas, Offset hub, double wound, double angle) {
    canvas
      ..save()
      ..translate(hub.dx, hub.dy)
      ..drawCircle(Offset.zero, wound, Deck.fill(const Color(0xFF5A2F1C)));
    for (var ring = 30.0; ring < wound; ring += 5) {
      canvas.drawCircle(
        Offset.zero,
        ring,
        Deck.fill(const Color(0x33000000))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    canvas
      ..rotate(angle)
      ..drawCircle(
        Offset.zero,
        60,
        Deck.fill(const Color(0x59F6EDDA))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      )
      ..drawCircle(Offset.zero, 27, Deck.fill(Deck.cream));
    for (var i = 0; i < 3; i++) {
      canvas
        ..drawRRect(
          RRect.fromLTRBR(24, -6, 60, 6, const Radius.circular(3)),
          Deck.fill(const Color(0xB3F6EDDA)),
        )
        ..rotate(2 * math.pi / 6)
        ..drawRRect(
          RRect.fromLTRBR(7, -4, 19, 4, const Radius.circular(4)),
          Deck.fill(Deck.dark),
        )
        ..rotate(2 * math.pi / 6);
    }
    canvas
      ..drawCircle(Offset.zero, 6, Deck.fill(Deck.dark))
      ..restore();
  }

  @override
  bool shouldRepaint(_ReelsPainter oldDelegate) =>
      turned != oldDelegate.turned || left != oldDelegate.left;
}

/// The case: orange plastic with holes for the speaker at its head.
class const DeckCase({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF7683A), Color(0xFFE24A1E)],
      ),
    ),
    child: child,
  );
}

class const SpeakerHoles({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _Holes(), size: Size.infinite);
}

class const _Holes() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const pitch = 9.0;
    final across = size.width ~/ pitch;
    final inset = (size.width - (across - 1) * pitch) / 2;
    for (var y = pitch / 2; y < size.height; y += pitch) {
      for (var x = 0; x < across; x++) {
        final at = Offset(inset + x * pitch, y);
        canvas
          ..drawCircle(
            at.translate(0, 0.9),
            2.7,
            Deck.fill(const Color(0x40FFFFFF)),
          )
          ..drawCircle(at, 2.5, Deck.fill(const Color(0xFF7A2208)));
      }
    }
  }

  @override
  bool shouldRepaint(_Holes oldDelegate) => false;
}
