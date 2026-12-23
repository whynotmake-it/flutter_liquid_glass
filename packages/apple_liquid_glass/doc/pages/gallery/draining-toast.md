---
title: Draining toast
---

# Draining toast

A toast whose color runs out from the right as the time to take the action back does.

*Recording: Archive the letter drops a toast from the top, full of blue. The blue drains toward its left end until a tap on Undo sends the toast away.*

An Undo that disappears without warning is a small cruelty. Here the toast shows how long the offer
stands: full when it lands, empty when it goes.

`showGlassToast` shows any widget, so this one uses no part of `GlassToast`. It is a `GlassSurface`
with a rectangle painted in it, cut round by the glass. The `GlassToaster` still places it, drops it in,
stacks it with others, sends it off on a swipe and keeps the time.

## Worth taking

**Give both the same duration.** The toaster doesn't tell a toast how long it has, so the app hands
one value to the two of them. The bar and the toast then end together:

```dart
const stays = Duration(seconds: 4);
showGlassToast(
  context: context,
  duration: stays,
  builder: (context, toast) => DrainingToast(
    message: 'Moved to Archive',
    action: 'Undo',
    duration: stays,
    onAction: () {
      toast.dismiss();
      undo();
    },
  ),
);
```

**Tell the toaster there is an action.** While a screen reader is navigating, a toast with something
to press waits for its user. A toast of your own says so by wrapping its button in
`GlassToastAction`.

**Null means it stays.** With no duration the toast keeps its full color, which is what an offline
notice wants.

Two things the look doesn't do. The toaster waits while a mouse rests on the toast or a finger holds it,
and the color drains on. And with animations turned off in the system, an `AnimationController` runs
twenty times as fast, so the color is gone at once. The drain is a clock more than an animation: give
its controller `animationBehavior: AnimationBehavior.preserve` and it keeps time there too.

`example/lib/looks/draining_toast.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A toast whose color drains away with the time left to take it back.
///
/// `showGlassToast` shows whatever its builder returns, so this is a
/// `GlassSurface` of the app's own; the toaster keeps the place, the springs,
/// the swipe and the timer. `GlassToastAction` marks the button, so a screen
/// reader's toast waits for it.
class const DrainingToast({
  required final String message,
  required final String action,
  required final VoidCallback onAction,

  /// How long the toast stays, or null where it stays full.
  required final Duration? duration,
  super.key,
}) extends StatefulWidget {
  static const color = Color(0xFF1E9BF0);

  @override
  State<DrainingToast> createState() => _DrainingToastState();
}

class _DrainingToastState()
    extends State<DrainingToast>
    with SingleTickerProviderStateMixin {
  late final _left = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.duration != null) _left.reverse();
  }

  @override
  void dispose() {
    _left.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    child: CustomPaint(
      painter: _LevelPainter(_left),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 8, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: GlassDefaultTextStyle(
                role: GlassTextRole.subheadline,
                style: const TextStyle(fontWeight: FontWeight.w600),
                child: Text(widget.message),
              ),
            ),
            const SizedBox(width: 6),
            GlassToastAction(
              child: GlassButton.plain(
                onPressed: widget.onAction,
                style: GlassButton.styleFrom(
                  foregroundColor: GlassColors.label,
                ),
                child: Text(widget.action),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LevelPainter(final Animation<double> left) extends CustomPainter {
  this : super(repaint: left);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(0, 0, size.width * left.value, size.height),
    Paint()..color = DrainingToast.color.withValues(alpha: 0.28),
  );

  @override
  bool shouldRepaint(_LevelPainter oldDelegate) => left != oldDelegate.left;
}
```

See also: [Toast](widgets/toast), [Glass surface](glass/surface),
[Water tube](gallery/water-tube).
