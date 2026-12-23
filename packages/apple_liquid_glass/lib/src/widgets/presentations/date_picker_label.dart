part of 'date_picker.dart';

class const _CompactLabel({
  required final String text,
  required final double minHeight,
  required final bool open,
  required final bool enabled,
  required final FocusNode focusNode,
  required final WidgetStatesController statesController,
  required final GlassDatePickerStyle look,
  required final String? semanticLabel,
  required final void Function(BuildContext anchor) onOpen,
  // What the label shows where [text] does not fit on its line, cut short
  // in turn where it does not fit either: a date's numeric form.
  final String? fallback,
  super.key,
}) extends StatefulWidget {
  @override
  State<_CompactLabel> createState() => _CompactLabelState();
}

class _CompactLabelState() extends State<_CompactLabel> {
  late final _motion = DatePickerLabelMotion(
    clock: MotionClockScope.of(context),
  );
  late final List<Interaction> _press = [
    PressInteraction(
      onHighlightChanged: (double t, {required bool highlighted}) =>
          highlighted ? _motion.press(t) : _motion.release(t),
      onTap: (_) => widget.onOpen(context),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final loc = GlassLocalizations.of(context);
    final scale = GlassTextScale.of(
      context,
      max: _DatePickerLook.maxTextScale,
      role: GlassDatePickerStyleInternal.labelRole,
    );
    final label = widget.semanticLabel;
    final color = widget.open ? look.accentColor! : look.labelColor!;
    final enabled = widget.enabled;
    final style = scale
        .resolve(look.labelTextStyle!)
        .merge(
          MediaQuery.boldTextOf(context)
              ? const TextStyle(fontWeight: FontWeight.bold)
              : null,
        )
        .copyWith(color: color);
    final live = _motion.select((m) {
      final dim = enabled ? m.highlight.clamp(0.0, 1.0) : 1.0;
      return dim >= 1
          ? style
          : style.copyWith(color: color.withValues(alpha: color.a * dim));
    });
    Widget text(String text) =>
        _LabelText(text, style: style, live: live, scale: scale);
    return MotionScope(
      motion: _motion,
      child: InputRegion(
        interactions: _press,
        enabled: widget.enabled,
        focusNode: widget.focusNode,
        statesController: widget.statesController,
        semantics: SemanticsProperties(
          label: label == null
              ? widget.text
              : loc.compactDatePickerLabel(label, widget.text),
          button: true,
          expanded: widget.open,
          hint: loc.compactDatePickerHint,
        ),
        child: ExcludeSemantics(
          child: glassPickerHighlight(
            look.highlightsAt(context),
            states: widget.statesController,
            child: Container(
              constraints: BoxConstraints(minHeight: widget.minHeight),
              padding: const EdgeInsets.symmetric(
                horizontal: _DatePickerLook.labelPadding,
                vertical: _DatePickerLook.labelVerticalPadding,
              ),
              decoration: widget.enabled
                  ? ShapeDecoration(
                      color: look.labelFillColor,
                      shape: const StadiumBorder(),
                    )
                  : null,
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: switch (widget.fallback) {
                  final fallback? => _FirstThatFits(
                    children: [text(widget.text), text(fallback)],
                  ),
                  null => text(widget.text),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows its first child where it fits on its line in the width it is
/// given, else its second, cut short at its end where that does not fit
/// either: a compact date picker's date falls back to its numeric form
/// before it is cut (iOS 27.2 simulator: "Nov 14, 2026" turns "14/11/2026"
/// in a dateAndTime picker 160 wide at XS, and is cut at 160 at L). Both
/// lay out; only the one shown paints and takes touches.
class const _FirstThatFits({required super.children})
    extends MultiChildRenderObjectWidget {
  this : assert(children.length == 2, 'A text and its fallback.');

  @override
  _RenderFirstThatFits createRenderObject(BuildContext context) =>
      _RenderFirstThatFits();
}

class _FitsParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderFirstThatFits()
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FitsParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FitsParentData> {
  bool _fallsBack = false;

  RenderBox get _preferred => firstChild!;
  RenderBox get _fallback => lastChild!;
  RenderBox get _shown => _fallsBack ? _fallback : _preferred;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FitsParentData) {
      child.parentData = _FitsParentData();
    }
  }

  bool _fits(double maxWidth) =>
      _preferred.getMaxIntrinsicWidth(double.infinity) <= maxWidth;

  @override
  double computeMinIntrinsicWidth(double height) => math.min(
    _preferred.getMinIntrinsicWidth(height),
    _fallback.getMinIntrinsicWidth(height),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _preferred.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      (_fits(width) ? _preferred : _fallback).getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      (_fits(width) ? _preferred : _fallback).getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      (_fits(constraints.maxWidth) ? _preferred : _fallback).getDryLayout(
        constraints,
      );

  @override
  void performLayout() {
    _fallsBack = !_fits(constraints.maxWidth);
    _preferred.layout(constraints, parentUsesSize: true);
    _fallback.layout(constraints, parentUsesSize: true);
    size = _shown.size;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _shown.getDistanceToActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _shown.hitTest(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.paintChild(_shown, offset);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitor(_shown);
}

/// A date label and a time label in one row, the time at its own width
/// and the date in the width left beside it, 4 points apart at the
/// trailing side: the date falls back and is cut, never wrapped below the
/// time, below the accessibility sizes (iOS 27.2 simulator).
class const _LabelRow({required super.children})
    extends MultiChildRenderObjectWidget {
  this : assert(children.length == 2, 'A date and a time.');

  @override
  _RenderLabelRow createRenderObject(BuildContext context) =>
      _RenderLabelRow(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderLabelRow renderObject) {
    renderObject.textDirection = Directionality.of(context);
  }
}

class _RenderLabelRow(var TextDirection _textDirection)
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FitsParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FitsParentData> {
  static const double _gap = _DatePickerLook.labelGap;

  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _date => firstChild!;
  RenderBox get _time => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FitsParentData) {
      child.parentData = _FitsParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _date.getMinIntrinsicWidth(height) +
      _gap +
      _time.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _date.getMaxIntrinsicWidth(height) +
      _gap +
      _time.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) => math.max(
    _date.getMinIntrinsicHeight(double.infinity),
    _time.getMinIntrinsicHeight(double.infinity),
  );

  @override
  double computeMaxIntrinsicHeight(double width) => math.max(
    _date.getMaxIntrinsicHeight(double.infinity),
    _time.getMaxIntrinsicHeight(double.infinity),
  );

  // The date takes the width the time leaves.
  static BoxConstraints _dateConstraints(
    BoxConstraints constraints,
    double timeWidth,
  ) => constraints.loosen().copyWith(
    maxWidth: math.max(0, constraints.maxWidth - timeWidth - _gap),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final time = _time.getDryLayout(constraints.loosen());
    final date = _date.getDryLayout(_dateConstraints(constraints, time.width));
    return constraints.constrain(
      Size(
        date.width + _gap + time.width,
        math.max(date.height, time.height),
      ),
    );
  }

  @override
  void performLayout() {
    final date = _date;
    final time = _time;
    time.layout(constraints.loosen(), parentUsesSize: true);
    date.layout(
      _dateConstraints(constraints, time.size.width),
      parentUsesSize: true,
    );
    size = constraints.constrain(
      Size(
        date.size.width + _gap + time.size.width,
        math.max(date.size.height, time.size.height),
      ),
    );
    final timeLeft = _textDirection == TextDirection.ltr
        ? size.width - time.size.width
        : 0.0;
    final dateLeft = _textDirection == TextDirection.ltr
        ? timeLeft - _gap - date.size.width
        : time.size.width + _gap;
    (date.parentData! as _FitsParentData).offset = Offset(
      dateLeft,
      (size.height - date.size.height) / 2,
    );
    (time.parentData! as _FitsParentData).offset = Offset(
      timeLeft,
      (size.height - time.size.height) / 2,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// A label's line as a [Text] to finders and tests, drawn by a paragraph
/// that takes its style from [live] as a touch dims it, without a rebuild:
/// one line, cut short at its end.
///
/// [Text.style] is the style at rest. It reads in the direction of its own
/// first letter, as UIKit's label does: right to left, an English "7:41 AM"
/// still reads left to right (iOS 27.2 simulator).
class const _LabelText(
  super.data, {
  required TextStyle super.style,
  required final GlassTextScale scale,
  required final ValueListenable<TextStyle> live,
}) extends Text {
  this : super(maxLines: 1, overflow: TextOverflow.ellipsis);

  @override
  Widget build(BuildContext context) => MotionText(
    data!,
    style: live,
    maxLines: maxLines,
    overflow: overflow,
    textScaler: scale.scaler,
    textDirection: _firstStrong(data!),
  );
}

final _strong = RegExp(r'[\p{L}\u200E\u200F\u061C]', unicode: true);

final _rightToLeft = RegExp(
  r'[\p{Script=Hebrew}\p{Script=Arabic}\p{Script=Syriac}\p{Script=Thaana}'
  r'\p{Script=Nko}\p{Script=Samaritan}\p{Script=Mandaic}\p{Script=Adlam}'
  r'\p{Script=Hanifi_Rohingya}\u200F\u061C]',
  unicode: true,
);

TextDirection? _firstStrong(String text) => switch (_strong.firstMatch(text)) {
  null => null,
  final strong when _rightToLeft.hasMatch(strong[0]!) => TextDirection.rtl,
  _ => TextDirection.ltr,
};
