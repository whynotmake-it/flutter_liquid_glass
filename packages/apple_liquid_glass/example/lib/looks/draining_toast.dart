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
