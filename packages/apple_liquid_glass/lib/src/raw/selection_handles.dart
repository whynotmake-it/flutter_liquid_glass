import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// UIKit's selection handles: a stem 2 wide and as tall as the line, rounded by
/// 1, with a dot 16.5 across centered on it, above the stem at the start and
/// below it at the end, overlapping it by 3.
///
/// A caret has none, but its box still takes a drag.
///
/// Measured on the iOS 27.2 simulator (text field passport, "Selection").
@internal
@immutable
class LollipopControls(
  /// The color of the stem and its dot.
  final Color color,
) extends TextSelectionControls with TextSelectionHandleControls {
  /// Creates handles drawn in [color].
  this;

  // Equal controls keep a field's selection overlay, its handles and loupe
  // with it, across the field's builds.
  @override
  bool operator ==(Object other) =>
      other is LollipopControls &&
      other.runtimeType == runtimeType &&
      other.color == color;

  @override
  int get hashCode => color.hashCode;

  static const double _dot = 16.5;
  static const double _stem = 2;
  static const double _overlap = 3;

  @override
  Size getHandleSize(double textLineHeight) =>
      Size(_dot, textLineHeight + _dot - _overlap);

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) {
    final size = getHandleSize(textLineHeight);
    return switch (type) {
      TextSelectionHandleType.collapsed => SizedBox.fromSize(size: size),
      TextSelectionHandleType.left ||
      TextSelectionHandleType.right => CustomPaint(
        size: size,
        painter: _Lollipop(
          color: color,
          line: textLineHeight,
          dotFirst: type == TextSelectionHandleType.left,
        ),
      ),
    };
  }

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) {
    final size = getHandleSize(textLineHeight);
    return switch (type) {
      TextSelectionHandleType.left => Offset(size.width / 2, size.height),
      TextSelectionHandleType.right => Offset(size.width / 2, textLineHeight),
      TextSelectionHandleType.collapsed => Offset(
        size.width / 2,
        textLineHeight + (size.height - textLineHeight) / 2,
      ),
    };
  }
}

class const _Lollipop({
  required final Color color,
  required final double line,
  required final bool dotFirst,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dot = LollipopControls._dot;
    const stem = LollipopControls._stem;
    final paint = Paint()..color = color;
    final stemTop = dotFirst ? dot - LollipopControls._overlap : 0.0;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH((dot - stem) / 2, stemTop, stem, line),
          const Radius.circular(stem / 2),
        ),
        paint,
      )
      ..drawCircle(
        Offset(dot / 2, dotFirst ? dot / 2 : size.height - dot / 2),
        dot / 2,
        paint,
      );
  }

  @override
  bool shouldRepaint(_Lollipop oldDelegate) =>
      color != oldDelegate.color ||
      line != oldDelegate.line ||
      dotFirst != oldDelegate.dotFirst;
}
