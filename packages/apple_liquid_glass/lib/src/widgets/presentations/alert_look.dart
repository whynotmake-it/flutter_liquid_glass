part of 'alert.dart';

/// An action's capsule and label. Its zone of the alert's [InputZones]
/// takes its input and speaks for it to assistive technology, so a label
/// that is plain text is not read twice.
class const _AlertButton({
  required final GlassAlertAction action,
  required final ValueListenable<Set<WidgetState>> states,
  required final GlassHighlight highlight,
  required final TextStyle label,
  required final Color fill,
  required final double height,
  required final double textInset,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CapsulePainter(states: states, highlight: highlight, fill: fill),
    child: SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: textInset),
        child: Center(
          child: ExcludeSemantics(
            excluding: glassLabelTextOf(action.child) != null,
            child: DefaultTextStyle(
              style: label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              child: action.child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// An action's capsule: its fill at [_AlertLook.pressedFillOpacity] of
/// itself while pressed, and at [GlassHighlights.hoverDimOf] it
/// under the pointer, and the focus ring outside it. The hover look is an
/// approximation by the rule of [GlassHighlights], not measured on the
/// platform.
class _CapsulePainter({
  required final ValueListenable<Set<WidgetState>> states,
  required final GlassHighlight highlight,
  required final Color fill,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([states, highlight]));

  @override
  void paint(Canvas canvas, Size size) {
    const pressed = _AlertLook.pressedFillOpacity;
    final dim = states.value.contains(WidgetState.pressed)
        ? pressed
        : 1 + (GlassHighlights.hoverDimOf(pressed) - 1) * highlight.hovered;
    final paint = Paint();
    paint.color = fill.withValues(alpha: fill.a * dim);
    final body = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(size.shortestSide / 2)),
      paint,
    );
    highlight.paint(
      canvas,
      shape: LiquidRoundedSuperellipse.capsule,
      body: body,
      wash: false,
    );
  }

  @override
  bool shouldRepaint(_CapsulePainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.highlight != highlight ||
      oldDelegate.states.value != states.value;
}

abstract final class _AlertLook() {
  /// The shade at the bottom of an alert whose content scrolls: its height,
  /// its darkest black and the scroll left over which it fades in.
  static const double scrollEdgeHeight = 2;
  static const double scrollEdgeOpacity = 0.045;
  static const double scrollEdgeFade = 6;

  /// The message line-height multiplier from the UIKit layout captures.
  static const double messageHeight = 1.2;

  /// The preferred action's semibold weight from the UIKit layout captures.
  static const FontWeight preferredWeight = FontWeight.w600;

  /// The single header's regular weight from the UIKit layout captures.
  static const FontWeight singleHeaderWeight = FontWeight.w400;

  /// The text scale cap. At AX3 UIKit draws the title and actions at 40
  /// (2.35x) and the message at 36 (2.4x) (alert passport, iOS 27.2
  /// simulator); larger sizes are not measured.
  static const double maxTextScale = 2.4;

  /// The opacity of a pressed button's fill, relative to its normal fill.
  static const double pressedFillOpacity = 0.4;

  // Text fields (alerts passport, 27.2; their geometry is the metrics'): the
  // text 15 in from a row's sides (the filled text field border style,
  // whose height and inset the rows take), a hairline of (60, 60, 67) at
  // 0.1765 between rows (dark not measured, the same share of the dark
  // label), the caret (66, 107, 242).
  static const fieldSeparator = GlassDynamicColor.withBrightness(
    color: Color(0x2D3C3C43),
    darkColor: Color(0x2DEBEBF5),
  );
}
