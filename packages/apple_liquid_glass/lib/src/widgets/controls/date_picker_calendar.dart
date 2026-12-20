part of 'date_picker.dart';

/// The month title of a glass date picker, a part of its look a raw date
/// picker's [RawGlassDatePicker.titleBuilder] may keep: the month and year in
/// [style] and [color], in [accentColor] while the wheels show, and a chevron
/// in [accentColor] 7.67 points after it that turns toward pointing down as the
/// wheels come (6.33 by 11.67 points, a 2.1 point stroke).
///
/// Measured on iOS 27 (date picker passport, "Implementation notes").
///
/// See also:
///
///  * [RawGlassDatePicker.titleBuilder], which may keep it.
///  * [GlassDatePickerArrowChevron], the arrows beside it.
///  * [GlassDatePicker], the calendar that draws it.
class const GlassDatePickerTitleLabel({
  /// The title, as the raw date picker describes it.
  required final GlassDatePickerTitleDetails details,

  /// The title's color while the day grid shows, resolved.
  required final Color color,

  /// The chevron's color, and the title's while the wheels show, resolved.
  required final Color accentColor,

  /// The title's text style.
  required final TextStyle style,
  super.key,
}) extends StatelessWidget {
  /// Draws the title [details] describes.
  this;

  static const double _chevronGap = 7.67;
  static const Size _chevron = Size(6.33, 11.67);
  static const double _chevronStroke = 2.1;

  @override
  Widget build(BuildContext context) {
    final rtl = context.isRightToLeft;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            details.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(
              color: details.showsYearPicker ? accentColor : color,
            ),
          ),
        ),
        const SizedBox(width: _chevronGap),
        MotionTransition(
          rotation: details.chevronAngle,
          child: CustomPaint(
            size: _chevron,
            painter: GlassChevronPainter.stroke(
              color: accentColor,
              pointsLeft: rtl,
              stroke: _chevronStroke,
            ),
          ),
        ),
      ],
    );
  }
}

/// The chevron of a month arrow of a glass date picker, a part of its look a
/// raw date picker's [RawGlassDatePicker.arrowBuilder] may keep: 10 by 17.33
/// points with a 2.6 point stroke, pointing the arrow's way and shifted as iOS
/// 27 draws it, faint where the month it turns to may not be shown.
///
/// Measured on iOS 27: the size and the stroke (date picker passport, "Spec -
/// calendar"). NEAR, ours: the faint opacity; UIKit's calendar code names only
/// the arrows' colors.
///
/// See also:
///
///  * [RawGlassDatePicker.arrowBuilder], which may keep it.
///  * [GlassDatePickerTitleLabel], the title beside it.
///  * [GlassDatePicker], the calendar that draws it.
class const GlassDatePickerArrowChevron({
  /// The arrow, as the raw date picker describes it.
  required final GlassDatePickerArrowDetails details,

  /// The chevron's color, resolved.
  required final Color color,
  super.key,
}) extends StatelessWidget {
  /// Draws the chevron of the arrow [details] describes.
  this;

  static const Size _chevron = Size(10, 17.33);
  static const double _stroke = 2.6;
  static const double _shiftRight = 1;
  static const double _shiftLeft = -1.33;

  @override
  Widget build(BuildContext context) => Center(
    child: Transform.translate(
      offset: Offset(details.pointsRight ? _shiftRight : _shiftLeft, 0),
      child: Opacity(
        opacity: details.enabled ? 1 : _unavailableChevronOpacity,
        child: CustomPaint(
          size: _chevron,
          painter: GlassChevronPainter.stroke(
            color: color,
            pointsLeft: !details.pointsRight,
            stroke: _stroke,
          ),
        ),
      ),
    ),
  );
}

/// One day of a glass date picker's month, a part of its look a raw date
/// picker's [RawGlassDatePicker.dayBuilder] may keep: the day's number
/// centered on a disc as wide as the cell's shorter side, or 44 points across
/// at the accessibility text sizes, past the cell's edges, both colored by
/// the day's state.
///
/// The picked day sits on a disc of [color], or of [accentColor] when it is
/// today, its number in [selectedColor], or [onAccentColor] on the accent, in
/// [selectedStyle]. Today, not picked, draws its number in [accentColor] on a
/// disc of [todayFillColor]; any other day its number in [color]. A day that
/// cannot be picked draws its number in [unavailableColor] and no disc, so
/// that neither today's nor the picked day's shows on it. Focused from the
/// keyboard, the cell draws its focus ring inside the disc's edge, and a mouse
/// over it washes the disc, in [highlights].
///
/// Measured: today's disc and the look of a day that cannot be picked (calendar
/// passport, "Decorations, multi-date selection and unselectable days").
/// Measured on the iOS 27.2 simulator: the 44 point disc at AX3 (calendar
/// passport, "Geometry").
///
/// See also:
///
///  * [RawGlassDatePicker.dayBuilder], which may keep it.
///  * [GlassDatePicker], the calendar that draws it.
class const GlassDatePickerDayCell({
  /// The day, as the raw date picker describes it.
  required final GlassDatePickerDayDetails details,

  /// The number of a day that is neither picked nor today, and the disc
  /// behind the picked day when it is not today, resolved.
  required final Color color,

  /// Today's number, and the disc behind the picked day when it is today,
  /// resolved.
  required final Color accentColor,

  /// The picked day's number on a disc of [color], resolved.
  required final Color selectedColor,

  /// The picked day's number on a disc of [accentColor], resolved.
  required final Color onAccentColor,

  /// The number of a day that cannot be picked, resolved.
  required final Color unavailableColor,

  /// The disc behind today when it is not picked, resolved.
  required final Color todayFillColor,

  /// The number's text style, resolved at [scale].
  required final TextStyle style,

  /// The picked day's number's text style, resolved at [scale].
  required final TextStyle selectedStyle,

  /// The scale the number is drawn at, such as [GlassTextScale.fixed] for
  /// UIKit's day numbers below the accessibility sizes, where they keep
  /// their size; null for the ambient one.
  final GlassTextScale? scale,

  /// The focus ring's and the hover's colors, or null for those the ambient
  /// theme derives from [accentColor].
  final GlassHighlightLook? highlights,
  super.key,
}) extends StatelessWidget {
  /// Draws the day [details] describes.
  this;

  static const double _accessibleDisc = 44;

  @override
  Widget build(BuildContext context) {
    final picked = details.enabled && details.selected;
    final (Color number, Color? disc) = switch ((
      details.enabled,
      details.selected,
      details.today,
    )) {
      (false, _, _) => (unavailableColor, null),
      (_, true, true) => (onAccentColor, accentColor),
      (_, true, false) => (selectedColor, color),
      (_, false, true) => (accentColor, todayFillColor),
      (_, false, false) => (color, null),
    };
    return _DayCell(
      width: details.size.width,
      disc: GlassTextScale.of(context).isAccessibilitySize
          ? _accessibleDisc
          : math.min(details.size.width, details.size.height),
      fill: disc,
      states: details.statesListenable,
      highlights:
          highlights ?? GlassHighlightLook.of(context, tint: accentColor),
      child: Text(
        '${details.date.day}',
        textScaler: scale?.scaler,
        style: (picked ? selectedStyle : style).copyWith(color: number),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<GlassDatePickerDayDetails>('details', details),
    );
    properties.add(ColorProperty('color', color));
    properties.add(ColorProperty('accentColor', accentColor));
    properties.add(ColorProperty('selectedColor', selectedColor));
    properties.add(ColorProperty('onAccentColor', onAccentColor));
    properties.add(ColorProperty('unavailableColor', unavailableColor));
    properties.add(ColorProperty('todayFillColor', todayFillColor));
    style.debugFillProperties(properties, prefix: 'style.');
    selectedStyle.debugFillProperties(properties, prefix: 'selectedStyle.');
    properties.add(
      DiagnosticsProperty<GlassTextScale>('scale', scale, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<GlassHighlightLook>(
        'highlights',
        highlights,
        defaultValue: null,
      ),
    );
  }
}

typedef _DayLook = ({
  Color color,
  Color accentColor,
  Color selectedColor,
  Color onAccentColor,
  Color unavailableColor,
  Color todayFillColor,
  TextStyle style,
  TextStyle selectedStyle,
  GlassTextScale scale,
  GlassHighlightLook highlights,
});

/// The look a [GlassDatePicker] resolves for its days, read by each day its
/// calendar builds: a new look that equals the last builds no day again.
class const _DayLookScope({
  required final _DayLook look,
  required super.child,
}) extends InheritedWidget {
  static Widget day(BuildContext context, GlassDatePickerDayDetails details) {
    final look = context
        .dependOnInheritedWidgetOfExactType<_DayLookScope>()!
        .look;
    return GlassDatePickerDayCell(
      details: details,
      color: look.color,
      accentColor: look.accentColor,
      selectedColor: look.selectedColor,
      onAccentColor: look.onAccentColor,
      unavailableColor: look.unavailableColor,
      todayFillColor: look.todayFillColor,
      style: look.style,
      selectedStyle: look.selectedStyle,
      scale: look.scale,
      highlights: look.highlights,
    );
  }

  @override
  bool updateShouldNotify(_DayLookScope oldWidget) => look != oldWidget.look;
}

/// One day of the grid: [width] wide and as tall as its row, a [disc]
/// across, which may reach past the cell, filled with [fill] at its center
/// and the number centered on the disc, with the focus ring inside the
/// disc's edge and the hover's wash over it. It lays out and paints as the
/// Center, Container and Align it stands for, offset for offset.
class const _DayCell({
  required final double width,
  required final double disc,
  required final Color? fill,
  required final ValueListenable<Set<WidgetState>> states,
  required final GlassHighlightLook highlights,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderDayCell createRenderObject(BuildContext context) => _RenderDayCell(
    width: width,
    disc: disc,
    fill: fill,
    highlight: GlassHighlight(
      look: highlights,
      states: states,
      clock: MotionClockScope.of(context),
    ),
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, _RenderDayCell renderObject) {
    if (renderObject.width != width || renderObject.disc != disc) {
      renderObject.width = width;
      renderObject.disc = disc;
      renderObject.markNeedsLayout();
    }
    if (renderObject.fill != fill) {
      renderObject.fill = fill;
      renderObject.markNeedsPaint();
    }
    renderObject.highlight.states = states;
    renderObject.highlight.look = highlights;
    renderObject.following = followsMotion(context);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('disc', disc));
    properties.add(ColorProperty('fill', fill, defaultValue: null));
  }
}

class _RenderDayCell({
  required var double width,
  required var double disc,
  required var Color? fill,
  required final GlassHighlight highlight,
}) extends RenderProxyBox with RenderMotionFollowMixin {
  this {
    motionFollow.hear([(highlight, markNeedsPaint)]);
  }

  Offset _discOffset = Offset.zero;
  Offset _childOffset = Offset.zero;
  Size _discSize = Size.zero;

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
    final discBox = BoxConstraints.tight(Size(disc, disc));
    final discSize = discBox.constrain(Size.infinite);
    _discSize = discSize;
    _discOffset = Alignment.center.alongOffset(size - discSize as Offset);
    final child = this.child;
    if (child == null) return;
    child.layout(discBox.loosen(), parentUsesSize: true);
    _childOffset = Alignment.center.alongOffset(
      discSize - child.size as Offset,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => BoxConstraints.tightFor(
    width: width,
  ).enforce(constraints).constrain(Size.infinite);

  @override
  void paint(PaintingContext context, Offset offset) {
    final origin = offset + _discOffset;
    final rect = origin & _discSize;
    final fill = this.fill;
    final canvas = context.canvas;
    if (fill != null) {
      final paint = Paint();
      paint.color = fill;
      canvas.drawCircle(rect.center, rect.shortestSide / 2.0, paint);
    }
    final child = this.child;
    if (child != null) context.paintChild(child, origin + _childOffset);
    highlight.paint(
      context.canvas,
      shape: const LiquidOval(),
      body: rect,
      inside: true,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(_discOffset.dx, _discOffset.dy, 0, 1);
    transform.translateByDouble(_childOffset.dx, _childOffset.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: _discOffset + _childOffset,
      position: position,
      hitTest: (BoxHitTestResult result, Offset transformed) =>
          child.hitTest(result, position: transformed),
    );
  }
}
