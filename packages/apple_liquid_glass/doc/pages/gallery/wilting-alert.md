---
title: Wilting alert
---

# Wilting alert

An alert with a potted sprout over the question, which wilts while you read it.

*Recording: A button opens an alert with a green sprout in a pot. The stem bows, bobs and turns yellow over the question, and Ask Ida closes it.*

It opens green. By the time you reach the buttons the stem has bent over and gone yellow, and the
picture has answered the question.

The alert is still `showGlassAlert`. `GlassAlertStyle.builder` replaces the card and nothing around it:
the presentation dims the page, places the card, scales it in, takes Escape and Back, and closes when
an action is chosen.

```dart
showGlassAlert(
  context: context,
  style: GlassAlertStyle(
    builder: (context, details) => WiltingAlert(details: details),
  ),
  title: const Text('Leave the basil dry?'),
  actions: actions,
)
```

## Worth taking

**Fade with the presentation.** The card is a surface of its own, so it has to leave when the alert
does. `GlassAlertDetails.opacity` moves with the presentation, and a `MotionSelection` puts it into
the frame of the glass:

```dart
final frame = MotionSelection(
  () => GlassFrame(
    shape: const LiquidRoundedSuperellipse(radius: 40),
    opacity: details.opacity.value,
  ),
);
```

**Keep the buttons.** `GlassAlertActions` stands the actions side by side or in a column as iOS does,
gives the default one the keyboard focus and lets a finger slide from one to the next.
`GlassAlertFields` brings the text fields, if the alert has any. Your card goes around them.

**Slow and loose reads as alive.** One spring of 1.6 seconds with half the damping bends the stem,
turns the leaves and moves the color. It overshoots, and the sprout bobs. Only the color is clamped,
since yellow has nothing past it.

`example/lib/looks/wilting_alert.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// An alert of an app's own: a sprout that wilts over the question, on a
/// taller card.
///
/// A `GlassAlertStyle.builder` hands it the [details]. The presentation
/// dims the page, places and scales the card and closes it; the buttons are
/// `GlassAlertActions`, which order themselves and answer the keys.
class const WiltingAlert({
  required final GlassAlertDetails details,
  super.key,
}) extends StatefulWidget {
  static const leaf = Color(0xFF3DA35D);

  @override
  State<WiltingAlert> createState() => _WiltingAlertState();
}

class _WiltingAlertState() extends State<WiltingAlert> {
  final _droop = MotionValue<double>(0);
  late final _frame = MotionSelection(
    () => GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 40),
      opacity: widget.details.opacity.value,
    ),
  );

  @override
  void initState() {
    super.initState();
    withSpring(
      const Spring.response(1.6, dampingRatio: 0.5),
      () => _droop.target = 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final GlassAlertDetails(
      :title,
      :message,
      :actions,
      :form,
      :onChosen,
      :textFields,
    ) = widget.details;
    return SizedBox(
      width: 300,
      child: GlassSurface.live(
        role: GlassRole.panel,
        frame: _frame,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size(96, 84),
                painter: _SproutPainter(_droop),
              ),
              const SizedBox(height: 12),
              if (title != null)
                GlassDefaultTextStyle(
                  role: GlassTextRole.title3,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  child: title,
                ),
              if (message != null) ...[
                const SizedBox(height: 6),
                GlassDefaultTextStyle(
                  role: GlassTextRole.subheadline,
                  textAlign: TextAlign.center,
                  child: message,
                ),
              ],
              if (textFields.isNotEmpty) ...[
                const SizedBox(height: 14),
                GlassAlertFields(fields: textFields),
              ],
              const SizedBox(height: 18),
              GlassAlertActions(
                actions: actions,
                form: form,
                onChosen: onChosen,
                style: const GlassAlertStyle(
                  defaultActionFillColor: WiltingAlert.leaf,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SproutPainter(final MotionValue<double> droop) extends CustomPainter {
  this : super(repaint: droop);

  @override
  void paint(Canvas canvas, Size size) {
    final bend = droop.value;
    final color = Color.lerp(
      WiltingAlert.leaf,
      const Color(0xFFC49A3A),
      bend.clamp(0, 1),
    )!;
    final foot = Offset(size.width * 0.42, size.height - 16);
    final tip = Offset(
      foot.dx + 34 * bend,
      foot.dy - 52 + 26 * bend,
    );
    canvas.drawPath(
      Path()
        ..moveTo(foot.dx, foot.dy)
        ..quadraticBezierTo(foot.dx, tip.dy - 14 * bend, tip.dx, tip.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    final fill = Paint()..color = color;
    for (final (side, length) in const [(-1.0, 28.0), (1.0, 32.0)]) {
      canvas
        ..save()
        ..translate(tip.dx, tip.dy)
        ..rotate(side * (math.pi / 3.2 + bend * 0.5) + bend * 0.9)
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-length * 0.42, -length * 0.5, 0, -length)
            ..quadraticBezierTo(length * 0.42, -length * 0.5, 0, 0),
          fill,
        )
        ..restore();
    }
    canvas.drawPath(
      Path()..addPolygon([
        Offset(foot.dx - 18, foot.dy),
        Offset(foot.dx + 18, foot.dy),
        Offset(foot.dx + 13, size.height),
        Offset(foot.dx - 13, size.height),
      ], true),
      Paint()..color = const Color(0xFFC8643C),
    );
  }

  @override
  bool shouldRepaint(_SproutPainter oldDelegate) => droop != oldDelegate.droop;
}
```

See also: [Alert](widgets/alert), [Springs](motion/springs),
[Presentations](motion/presentations).
