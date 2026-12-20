import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_glyphs.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The clear button of a field, a part of its look a raw field's builder
/// may keep: a cross on a disc that calls [onPressed] (usually the details'
/// `clear`) and reads as a button labeled [semanticLabel], by default
/// [GlassLocalizations.clearTextLabel].
///
/// Each constructor draws one of iOS's glyphs: [GlassClearButton.textField]
/// a text field's disc with the cross cut out, at the field's font size, and
/// [GlassClearButton.searchField] a search field's cross painted on the
/// icon's fill. The button is its glyph's box; the field places it, and it
/// takes a finger in at least 44 by 44 points inside the boxes around it.
///
/// Focus from a hardware keyboard rings the disc in [focusColor], and a
/// pointer over it washes it in [hoverColor] as a glass body's hover does;
/// both are by default as every control draws them.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the text field's 19.67 point
/// image at the 17 point font, its disc 17 across and its cross 7 (text field
/// passport, "leftView / rightView, clear button"). From AX3 iOS draws that
/// glyph at the small symbol scale, where this one keeps growing with the
/// font. Measured on iOS 27: the search field's 20 point glyph (search
/// passport, "Spec - field"). The crosses' stroke, a fifth of the disc's
/// radius, is not measured.
///
/// See also:
///
///  * `GlassTextField` and `GlassSearchField`, which draw it.
///  * `GlassTextFieldDetails.clear` and `GlassSearchFieldDetails.clear`,
///    which it usually calls.
class GlassClearButton extends StatefulWidget {
  /// Creates the clear button of a text field whose text is `fontSize`
  /// points, drawn: the disc with the cross cut out, in black or white at a
  /// fifth, or a gray under Increase Contrast or Reduce Transparency.
  const GlassClearButton.textField({
    required this.onPressed,
    this.focusNode,
    this.statesController,
    this.focusColor,
    this.hoverColor,
    this.semanticLabel,
    double this._fontSize = 17,
    super.key,
  }) : _fill = null,
       _cross = null;

  /// Creates the clear button of a search field: a cross in `cross` painted
  /// on a disc of `fill`, the field's icon color.
  const GlassClearButton.searchField({
    required this.onPressed,
    required Color this._fill,
    required Color this._cross,
    this.focusNode,
    this.statesController,
    this.focusColor,
    this.hoverColor,
    this.semanticLabel,
    super.key,
  }) : _fontSize = null;

  /// Called when the button is tapped, or null to disable it.
  final VoidCallback? onPressed;

  /// The button's focus node, or null for its own.
  final FocusNode? focusNode;

  /// Where the button publishes its states, or null for its own.
  ///
  /// The button writes disabled and the states its input keeps; a state an
  /// app puts there, such as selected, stays.
  final WidgetStatesController? statesController;

  /// The ring around the disc focused from the keyboard; null derives it from
  /// systemBlue as every control's, and a transparent color draws none.
  final Color? focusColor;

  /// What a pointer over the disc adds to it; null for a pressed glass's wash
  /// at half strength, and a transparent color shows none.
  final Color? hoverColor;

  /// What accessibility reads for the button; the localized "Clear text" when
  /// null.
  final String? semanticLabel;

  final double? _fontSize;
  final Color? _fill;
  final Color? _cross;

  @override
  State<GlassClearButton> createState() => _GlassClearButtonState();
}

class _GlassClearButtonState()
    extends State<GlassClearButton>
    with ControlStates<GlassClearButton> {
  late final List<Interaction> _interactions = [
    PressInteraction(onTap: (t) => widget.onPressed?.call()),
  ];

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  Widget build(BuildContext context) {
    final fontSize = widget._fontSize;
    final glyph = fontSize == null
        ? SizedBox.square(
            dimension: _searchBox,
            child: Padding(
              padding: const EdgeInsets.all(
                (_searchBox - GlassCloseIconInternal.ink) / 2,
              ),
              child: _washed(
                _PaintedCross(fill: widget._fill!, cross: widget._cross!),
              ),
            ),
          )
        : SizedBox.square(
            dimension: _textFieldImage * fontSize / _textFieldFont,
            child: _washed(
              _CutCross(
                color: _textFieldColorOf(context),
                disc: _textFieldDisc * fontSize / _textFieldFont,
                cross: _textFieldCross * fontSize / _textFieldFont,
              ),
            ),
          );
    return InputRegion(
      interactions: _interactions,
      enabled: widget.onPressed != null,
      focusNode: widget.focusNode,
      statesController: widgetStates,
      reach: glassTargetReach,
      semantics: SemanticsProperties(
        label:
            widget.semanticLabel ??
            GlassLocalizations.of(context).clearTextLabel,
        button: true,
      ),
      child: ExcludeSemantics(child: glyph),
    );
  }

  Widget _washed(CustomPainter painter) => GlassHighlightPaint(
    states: widgetStates,
    focusColor: widget.focusColor,
    hoverColor: widget.hoverColor,
    shape: const LiquidOval(),
    wash: true,
    child: CustomPaint(size: Size.infinite, painter: painter),
  );

  // Black or white at a fifth; under Increase Contrast or Reduce
  // Transparency a gray: the darker one in light with Increase Contrast,
  // else systemGray (text field passport, iOS 27.2 simulator).
  static Color _textFieldColorOf(BuildContext context) {
    final traits = GlassTraits.of(context);
    final dark = traits.brightness == Brightness.dark;
    if (traits.highContrast || traits.reduceTransparency) {
      if (!dark && traits.highContrast) return const Color(0xFF636366);
      return GlassDynamicColor.resolve(GlassColors.systemGray, context);
    }
    return dark ? const Color(0x33FFFFFF) : const Color(0x33000000);
  }
}

/// The text field's image, disc and cross across, at its font size.
const double _textFieldImage = 19.67;
const double _textFieldDisc = 17;
const double _textFieldCross = 7;
const double _textFieldFont = 17;

/// The search field's glyph across.
const double _searchBox = 20;

/// The stroke of either cross, as a share of its disc's radius.
const double _strokeOfRadius = 0.2;

/// A disc [disc] across with a cross [cross] across cut out of it, so what
/// lies under the button shows through the cross.
class const _CutCross({
  required final Color color,
  required final double disc,
  required final double cross,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = disc / 2;
    final stroke = r * _strokeOfRadius;
    final half = (cross - stroke) / 2;
    final bounds = Rect.fromCircle(center: c, radius: r + 1);
    canvas
      ..saveLayer(bounds, Paint())
      ..drawCircle(c, r, Paint()..color = color);
    final cut = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(c + Offset(-half, -half), c + Offset(half, half), cut)
      ..drawLine(c + Offset(-half, half), c + Offset(half, -half), cut)
      ..restore();
  }

  @override
  bool shouldRepaint(_CutCross oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.disc != disc ||
      oldDelegate.cross != cross;
}

/// A disc of [fill] filling its box with a cross of [cross] painted on it.
class const _PaintedCross({
  required final Color fill,
  required final Color cross,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = math.min(size.width, size.height) / 2;
    canvas.drawCircle(c, r, Paint()..color = fill);
    final x = Paint()
      ..color = cross
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * _strokeOfRadius
      ..strokeCap = StrokeCap.round;
    final d = r * 0.36;
    canvas
      ..drawLine(c + Offset(-d, -d), c + Offset(d, d), x)
      ..drawLine(c + Offset(d, -d), c + Offset(-d, d), x);
  }

  @override
  bool shouldRepaint(_PaintedCross oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.cross != cross;
}
