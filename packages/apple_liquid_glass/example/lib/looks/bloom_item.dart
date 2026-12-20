import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The content of a bar's item as a flower: petals open behind the glyph
/// while a finger holds it, and stay open while the item is selected.
///
/// A `GlassNavigationBar.itemBuilder` or a `GlassToolbar.itemBuilder` hands
/// it the [details]; the capsule, the menu and the badge stay the bar's.
class const BloomItem({
  required final GlassBarItemDetails details,
  super.key,
}) extends StatefulWidget {
  @override
  State<BloomItem> createState() => _BloomItemState();
}

class _BloomItemState() extends State<BloomItem> {
  late final _open = MotionValue<double>(_target);

  double get _target => widget.details.states.contains(WidgetState.pressed)
      ? 1
      : widget.details.states.contains(WidgetState.selected)
      ? 0.8
      : 0;

  @override
  void didUpdateWidget(BloomItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_open.target == _target) return;
    withSpring(Spring.bouncy, () => _open.target = _target);
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: widget.details.item.icon == null ? null : _PetalPainter(_open),
    child: widget.details.child,
  );
}

class _PetalPainter(final MotionValue<double> open) extends CustomPainter {
  this : super(repaint: open);

  static const _petals = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = open.value;
    if (reach <= 0.01) return;
    final petal = Paint()..color = const Color(0xFFFF8FB4);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(reach * 0.5);
    for (var i = 0; i < _petals; i++) {
      canvas
        ..rotate(2 * math.pi / _petals)
        ..drawOval(
          Rect.fromCenter(
            center: Offset(0, -11 * reach),
            width: 13 * reach,
            height: 17 * reach,
          ),
          petal,
        );
    }
    canvas
      ..drawCircle(
        Offset.zero,
        11 * reach,
        Paint()..color = const Color(0xFFFFE08A),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PetalPainter oldDelegate) => open != oldDelegate.open;
}
