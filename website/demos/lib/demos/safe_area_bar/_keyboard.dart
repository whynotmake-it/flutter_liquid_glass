import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// Draws a keyboard over the bottom of [child] while a text field in it has
/// the focus, and puts its height into the view insets, as a phone does.
class const DrawnKeyboard({
  required final Widget child,
  final double height = 250,
  super.key,
}) extends StatefulWidget {
  @override
  State<DrawnKeyboard> createState() => _DrawnKeyboardState();
}

class _DrawnKeyboardState()
    extends State<DrawnKeyboard>
    with SingleTickerProviderStateMixin {
  late final _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late final _curve = CurvedAnimation(
    parent: _rise,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    _curve.dispose();
    _rise.dispose();
    super.dispose();
  }

  void _focusMoved() {
    final focused = FocusManager.instance.primaryFocus?.context;
    final typing =
        focused != null &&
        focused.mounted &&
        focused.findAncestorStateOfType<EditableTextState>() != null &&
        focused.findAncestorStateOfType<_DrawnKeyboardState>() == this;
    if (typing) {
      _rise.forward();
    } else {
      _rise.reverse();
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _curve,
    child: widget.child,
    builder: (context, child) {
      final media = MediaQuery.of(context);
      final inset = widget.height * _curve.value;
      return Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: media.copyWith(
              viewInsets: media.viewInsets.copyWith(bottom: inset),
              padding: media.padding.copyWith(
                bottom: math.max(0, media.viewPadding.bottom - inset),
              ),
            ),
            child: child!,
          ),
          if (inset > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: inset - widget.height,
              height: widget.height,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _Keys(GlassTraits.of(context).brightness),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Keys(final Brightness brightness) extends CustomPainter {
  static const _rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];

  @override
  void paint(Canvas canvas, Size size) {
    final dark = brightness == Brightness.dark;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Offset.zero & (size + const Offset(0, 40)),
        topLeft: const Radius.circular(24),
        topRight: const Radius.circular(24),
      ),
      Paint()..color = dark ? const Color(0xFF2B2B2D) : const Color(0xFFD5D8DD),
    );
    final key = Paint()
      ..color = dark ? const Color(0xFF6A6A6D) : const Color(0xFFFFFFFF);
    final pitch = (size.width - 8) / 10;
    void cap(Rect box, String text) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(8)),
        key,
      );
      final label = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            color: dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label
        ..paint(canvas, box.center - label.size.center(Offset.zero))
        ..dispose();
    }

    for (final (row, letters) in _rows.indexed) {
      final left = (size.width - pitch * letters.length) / 2;
      for (var i = 0; i < letters.length; i++) {
        cap(
          Rect.fromLTWH(left + i * pitch + 3, 14 + row * 54, pitch - 6, 43),
          letters[i],
        );
      }
    }
    cap(Rect.fromLTWH(size.width * 0.25, 176, size.width * 0.5, 43), 'space');
  }

  @override
  bool shouldRepaint(_Keys old) => old.brightness != brightness;
}
