part of 'list.dart';

/// Paints a row's separator over it.
class const _RowSeparator({
  required final Color color,
  required final double textStart,
  required final double editTextStart,
  required final ValueListenable<double>? edit,
  required final double? indent,
  required final double endIndent,
  required final ValueListenable<double>? leadingWidth,
  required final TextDirection direction,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderRowSeparator createRenderObject(BuildContext context) =>
      _RenderRowSeparator(
        color: color,
        textStart: textStart,
        editTextStart: editTextStart,
        edit: edit,
        indent: indent,
        endIndent: endIndent,
        leadingWidth: leadingWidth,
        direction: direction,
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderRowSeparator renderObject,
  ) {
    renderObject.color = color;
    renderObject
      ..textStart = textStart
      ..editTextStart = editTextStart
      ..edit = edit
      ..indent = indent
      ..endIndent = endIndent;
    renderObject.leadingWidth = leadingWidth;
    renderObject.direction = direction;
    renderObject.following = followsMotion(context);
  }
}

class _RenderRowSeparator({
  required var Color _color,
  required var double _textStart,
  required var double _editTextStart,
  required var ValueListenable<double>? _edit,
  required var double? _indent,
  required var double _endIndent,
  required var ValueListenable<double>? _leadingWidth,
  required var TextDirection _direction,
}) extends RenderProxyBox with RenderMotionFollowMixin {
  this {
    _hear();
  }

  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  // Where the row's content starts, which the text starts at past a
  // leading slot.
  double get textStart => _textStart;
  set textStart(double value) {
    if (value == _textStart) return;
    _textStart = value;
    markNeedsPaint();
  }

  // Where the content starts in editing, and how far into editing the row
  // is: the text's start moves between the two.
  double get editTextStart => _editTextStart;
  set editTextStart(double value) {
    if (value == _editTextStart) return;
    _editTextStart = value;
    markNeedsPaint();
  }

  ValueListenable<double>? get edit => _edit;
  set edit(ValueListenable<double>? value) {
    if (identical(value, _edit)) return;
    _edit = value;
    _hear();
    markNeedsPaint();
  }

  // The style's start of the separator, or null to follow the text.
  double? get indent => _indent;
  set indent(double? value) {
    if (value == _indent) return;
    _indent = value;
    markNeedsPaint();
  }

  double get endIndent => _endIndent;
  set endIndent(double value) {
    if (value == _endIndent) return;
    _endIndent = value;
    markNeedsPaint();
  }

  // The width of the row's leading slot, which moves the text and the
  // separator in.
  ValueListenable<double>? get leadingWidth => _leadingWidth;
  set leadingWidth(ValueListenable<double>? value) {
    if (identical(value, _leadingWidth)) return;
    _leadingWidth = value;
    _hear();
    markNeedsPaint();
  }

  TextDirection get direction => _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsPaint();
  }

  void _hear() => motionFollow.hear([
    if (_leadingWidth case final width?) (width, markNeedsPaint),
    if (_edit case final edit?) (edit, markNeedsPaint),
  ]);

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final end = _endIndent;
    final ltr = _direction == TextDirection.ltr;
    final content = switch (_edit) {
      null => _textStart,
      final edit => lerpDouble(_textStart, _editTextStart, edit.value)!,
    };
    final text = switch (_leadingWidth) {
      null => content,
      final width => content + width.value + _Metrics.leadingGap,
    };
    final start = _indent ?? math.max(text, _Metrics.separatorStart);
    final left = ltr ? start : end;
    final right = size.width - (ltr ? end : start);
    final line = Paint();
    line.color = _color;
    context.canvas.drawRect(
      Rect.fromLTRB(
        left,
        size.height - _Metrics.separatorThickness,
        right,
        size.height,
      ).shift(offset),
      line,
    );
  }
}

/// A row's text and its detail: side by side when each fits beside the
/// other on one line, the detail at the trailing edge, and the detail under
/// the text otherwise, or always while [stacked].
class const _ValueRow._({
  required final bool stacked,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  factory _ValueRow({
    required bool stacked,
    required Widget text,
    required Widget detail,
  }) => _ValueRow._(stacked: stacked, children: [text, detail]);

  @override
  _RenderValueRow createRenderObject(BuildContext context) => _RenderValueRow(
    stacked: stacked,
    direction: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, _RenderValueRow renderObject) {
    renderObject.stacked = stacked;
    renderObject.direction = Directionality.of(context);
  }
}

class _ValueRowParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderValueRow({
  required var bool _stacked,
  required var TextDirection _direction,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ValueRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ValueRowParentData> {
  // What floating point leaves of two widths that fit exactly.
  static const double _fitTolerance = 1e-3;

  bool get stacked => _stacked;
  set stacked(bool value) {
    if (value == _stacked) return;
    _stacked = value;
    markNeedsLayout();
  }

  TextDirection get direction => _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _text => firstChild!;
  RenderBox get _detail => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ValueRowParentData) {
      child.parentData = _ValueRowParentData();
    }
  }

  bool _stacks(double width) =>
      _stacked ||
      _text.getMaxIntrinsicWidth(double.infinity) +
              _Metrics.gap +
              _detail.getMaxIntrinsicWidth(double.infinity) >
          width + _fitTolerance;

  double _widthOf(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _text.getMinIntrinsicWidth(double.infinity),
    _detail.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) {
    final text = _text.getMaxIntrinsicWidth(double.infinity);
    final detail = _detail.getMaxIntrinsicWidth(double.infinity);
    return _stacked ? math.max(text, detail) : text + _Metrics.gap + detail;
  }

  double _height(double width, double Function(RenderBox, double) of) {
    if (_stacks(width)) {
      return of(_text, width) + _Metrics.stackedDetailGap + of(_detail, width);
    }
    final detail = _detail.getMaxIntrinsicWidth(double.infinity);
    return math.max(
      of(_text, math.max(0, width - _Metrics.gap - detail)),
      of(_detail, detail),
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (child, width) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (child, width) => child.getMaxIntrinsicHeight(width));

  // Lays the children out with [layout] and gives this row's size and
  // where the text and the detail go in it.
  (Size, Offset, Offset) _place(
    BoxConstraints constraints,
    ChildLayouter layout,
  ) {
    final width = _widthOf(constraints);
    final ltr = _direction == TextDirection.ltr;
    final detail = layout(_detail, BoxConstraints(maxWidth: width));
    if (_stacks(width)) {
      final text = layout(_text, BoxConstraints.tightFor(width: width));
      final size = constraints.constrain(
        Size(
          width,
          text.height + _Metrics.stackedDetailGap + detail.height,
        ),
      );
      return (
        size,
        Offset.zero,
        Offset(
          ltr ? 0 : width - detail.width,
          text.height + _Metrics.stackedDetailGap,
        ),
      );
    }
    final double textWidth = math.max(0, width - _Metrics.gap - detail.width);
    final text = layout(_text, BoxConstraints.tightFor(width: textWidth));
    final size = constraints.constrain(
      Size(width, math.max(text.height, detail.height)),
    );
    return (
      size,
      Offset(ltr ? 0 : width - textWidth, (size.height - text.height) / 2),
      Offset(
        ltr ? width - detail.width : 0,
        (size.height - detail.height) / 2,
      ),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).$1;

  @override
  void performLayout() {
    final (size, text, detail) = _place(
      constraints,
      ChildLayoutHelper.layoutChild,
    );
    this.size = size;
    (_text.parentData! as _ValueRowParentData).offset = text;
    (_detail.parentData! as _ValueRowParentData).offset = detail;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// A row's text and its trailing accessories, [_Metrics.gap] before each,
/// centered across the row.
///
/// The accessories take their room first, from the trailing end inwards,
/// each at most what is left of the row, and the text takes the rest, as
/// UIKit's content view ends where the first trailing slot begins. Where
/// that leaves the text less than half the row, the text keeps its longest
/// word, up to half the row, and the accessories narrow to what is left: an
/// accessory never runs past the row's end.
class const _AccessoryRow({required super.children})
    extends MultiChildRenderObjectWidget {
  @override
  _RenderAccessoryRow createRenderObject(BuildContext context) =>
      _RenderAccessoryRow(Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAccessoryRow renderObject,
  ) => renderObject.direction = Directionality.of(context);
}

class _AccessoryRowParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderAccessoryRow(var TextDirection _direction)
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _AccessoryRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _AccessoryRowParentData> {
  // What floating point leaves of two widths that fit exactly.
  static const double _fitTolerance = 1e-3;

  TextDirection get direction => _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _text => firstChild!;

  List<RenderBox> get _accessories {
    final accessories = <RenderBox>[];
    var child = childAfter(_text);
    while (child != null) {
      accessories.add(child);
      child = childAfter(child);
    }
    return accessories;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _AccessoryRowParentData) {
      child.parentData = _AccessoryRowParentData();
    }
  }

  double _sum(double Function(RenderBox) of) {
    var sum = 0.0;
    var child = firstChild;
    while (child != null) {
      sum += of(child);
      child = childAfter(child);
    }
    return sum + _Metrics.gap * (childCount - 1);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _sum((child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _sum((child) => child.getMaxIntrinsicWidth(height));

  // The widths the accessories take in [width], last first, each at most
  // what is left once [floor] is kept for the text, from [widthOf].
  List<double> _accessoryWidths(
    double width,
    double floor,
    double Function(RenderBox, double) widthOf,
  ) {
    final accessories = _accessories;
    final widths = List<double>.filled(accessories.length, 0);
    var room = width - floor - _Metrics.gap * accessories.length;
    for (var i = accessories.length - 1; i >= 0; i--) {
      widths[i] = widthOf(accessories[i], math.max(0, room));
      room -= widths[i];
    }
    return widths;
  }

  double _textWidth(double width, List<double> accessories) => math.max(
    0,
    width - accessories.fold(0.0, (sum, w) => sum + w + _Metrics.gap),
  );

  // The accessories' widths in [width], laid out again with the text's
  // floor where they leave the text less than half the row.
  List<double> _fit(
    double width,
    double Function(RenderBox, double) widthOf,
  ) {
    final widths = _accessoryWidths(width, 0, widthOf);
    final half = width / 2;
    final text = _textWidth(width, widths);
    if (text + _fitTolerance >= half) return widths;
    final floor = math.min(_text.getMinIntrinsicWidth(double.infinity), half);
    if (text + _fitTolerance >= floor) return widths;
    return _accessoryWidths(width, floor, widthOf);
  }

  double _widthOf(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : getMaxIntrinsicWidth(double.infinity);

  double _height(double width, double Function(RenderBox, double) of) {
    final widths = _fit(
      width,
      (child, room) =>
          math.min(child.getMaxIntrinsicWidth(double.infinity), room),
    );
    final accessories = _accessories;
    var height = of(_text, _textWidth(width, widths));
    for (var i = 0; i < accessories.length; i++) {
      height = math.max(height, of(accessories[i], widths[i]));
    }
    return height;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (child, width) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (child, width) => child.getMaxIntrinsicHeight(width));

  // Lays the children out with [layout] and gives this row's size and
  // where each child goes in it, the text first.
  (Size, List<Offset>) _place(
    BoxConstraints constraints,
    ChildLayouter layout,
  ) {
    final width = _widthOf(constraints);
    final maxHeight = constraints.maxHeight;
    final laid = <RenderBox, Size>{};
    final widths = _fit(
      width,
      (child, room) => (laid[child] = layout(
        child,
        BoxConstraints(maxWidth: room, maxHeight: maxHeight),
      )).width,
    );
    final sizes = [for (final child in _accessories) laid[child]!];
    final textWidth = _textWidth(width, widths);
    final text = layout(
      _text,
      BoxConstraints(
        minWidth: textWidth,
        maxWidth: textWidth,
        maxHeight: maxHeight,
      ),
    );
    final height = sizes.fold(text.height, (h, s) => math.max(h, s.height));
    final size = constraints.constrain(Size(width, height));
    final ltr = _direction == TextDirection.ltr;
    Offset at(double start, Size child) => Offset(
      ltr ? start : size.width - start - child.width,
      (size.height - child.height) / 2,
    );
    final offsets = [at(0, text)];
    var start = textWidth;
    for (final child in sizes) {
      start += _Metrics.gap;
      offsets.add(at(start, child));
      start += child.width;
    }
    return (size, offsets);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).$1;

  @override
  void performLayout() {
    final (size, offsets) = _place(constraints, ChildLayoutHelper.layoutChild);
    this.size = size;
    var child = firstChild;
    for (final offset in offsets) {
      (child!.parentData! as _AccessoryRowParentData).offset = offset;
      child = childAfter(child);
    }
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToHighestActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// A row's leading slot: [_Metrics.leadingWidth] wide with the symbol
/// centered, or as wide as a wider image, which it never squeezes.
class const _LeadingSlot({
  // The slot's least width at the text size.
  required final double width,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderLeadingSlot createRenderObject(BuildContext context) =>
      _RenderLeadingSlot(width);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLeadingSlot renderObject,
  ) => renderObject.width = width;
}

class _RenderLeadingSlot(var double _width) extends RenderShiftedBox {
  this : super(null);

  double get width => _width;
  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(_width, child?.getMinIntrinsicWidth(height) ?? 0);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(_width, child?.getMaxIntrinsicWidth(height) ?? 0);

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size(_width, 0));
      return;
    }
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(
      Size(
        math.max(_width, child.size.width),
        child.size.height,
      ),
    );
    (child.parentData! as BoxParentData).offset = Offset(
      (size.width - child.size.width) / 2,
      (size.height - child.size.height) / 2,
    );
  }
}

/// Sizes a label as tall as a `UILabel` with its text: each line's height
/// rounded up to the device pixel, where the text engine rounds it to a
/// whole point (20.33 points for 17 point SF Pro at 3x).
class const _LabelHeight({required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLabelHeight(GlassTraits.of(context).viewPixelRatio);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderLabelHeight).pixelRatio = GlassTraits.of(context)
        .viewPixelRatio;
  }
}

class _RenderLabelHeight(var double _pixelRatio) extends RenderProxyBox {
  // The engine reports line heights in single precision: a line of
  // exactly 47 pixels can come back a millionth of a pixel over.
  static const double _pixelTolerance = 1e-3;

  double get pixelRatio => _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsLayout();
  }

  double? _line;

  double _height(double height) {
    final line = _line;
    if (line == null) return height;
    final rounded = line.roundToDouble();
    if (rounded <= 0) return height;
    final lines = (height / rounded).round();
    if (lines < 1 || (lines * rounded - height).abs() > 0.01) return height;
    return (lines * line * _pixelRatio - _pixelTolerance).ceilToDouble() /
        _pixelRatio;
  }

  static RenderParagraph? _paragraph(RenderBox child) {
    RenderObject? box = child;
    while (box is RenderProxyBox) {
      box = box.child;
    }
    return box is RenderParagraph && box.size == child.size ? box : null;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(super.computeMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final size = child.getDryLayout(constraints);
    return constraints.constrain(Size(size.width, _height(size.height)));
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      _line = null;
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    _line = _paragraph(
      child,
    )?.getFullHeightForCaret(const TextPosition(offset: 0));
    size = constraints.constrain(
      Size(child.size.width, _height(child.size.height)),
    );
  }
}

/// A lifted row's shadow outside its card, black at 0.2 with a blur of 16,
/// 2 down, scaled by [lift] as it lands; inside the card nothing, as the
/// lifted fill shows what lies under it. Every row has one, so lifting a
/// row keeps its elements, and the touch that lifted it.
class const _LiftShadow({
  required final ValueListenable<double>? lift,
  required final BorderRadius radius,
  required Widget super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderLiftShadow createRenderObject(BuildContext context) =>
      _RenderLiftShadow(lift, radius);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLiftShadow renderObject,
  ) {
    renderObject
      ..lift = lift
      ..radius = radius;
  }
}

class _RenderLiftShadow(
  var ValueListenable<double>? _lift,
  var BorderRadius _radius,
) extends RenderProxyBox {
  ValueListenable<double>? get lift => _lift;
  set lift(ValueListenable<double>? value) {
    if (identical(value, _lift)) return;
    if (attached) _lift?.removeRenderListener(markNeedsPaint);
    _lift = value;
    if (attached) _lift?.addRenderListener(markNeedsPaint);
    markNeedsPaint();
  }

  BorderRadius get radius => _radius;
  set radius(BorderRadius value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _lift?.addRenderListener(markNeedsPaint);
  }

  @override
  void detach() {
    _lift?.removeRenderListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final lift = _lift?.value ?? 0;
    if (lift > 0) {
      final box = offset & size;
      final card = LiquidRoundedSuperellipse.vertical(
        top: _radius.topLeft.x,
        bottom: _radius.bottomLeft.x,
      );
      const reach = _Metrics.liftShadowBlur * 3;
      final outside = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(box.inflate(reach))
        ..addPath(card.getOuterPath(box), Offset.zero);
      final canvas = context.canvas;
      canvas.save();
      canvas.clipPath(outside);
      final shadow = Paint();
      shadow.color = Color.fromRGBO(
        0,
        0,
        0,
        _Metrics.liftShadowOpacity * lift,
      );
      shadow.maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        _Metrics.liftShadowBlur * lift,
      );
      canvas.drawPath(
        card.getOuterPath(
          box.shift(Offset(0, _Metrics.liftShadowOffset * lift)),
        ),
        shadow,
      );
      canvas.restore();
    }
    super.paint(context, offset);
  }
}

/// A row's content inset at its start and end, moving from [start] and
/// [end] to [editStart] and [editEnd] as the row goes into editing
/// ([progress]), laid out again each frame of the change.
class const _EditPadding({
  required final double start,
  required final double editStart,
  required final double end,
  required final double editEnd,
  required final ValueListenable<double> progress,
  required final TextDirection direction,
  required Widget super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderEditPadding createRenderObject(BuildContext context) =>
      _RenderEditPadding(
        start: start,
        editStart: editStart,
        end: end,
        editEnd: editEnd,
        progress: progress,
        direction: direction,
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderEditPadding renderObject,
  ) {
    renderObject
      ..start = start
      ..editStart = editStart
      ..end = end
      ..editEnd = editEnd
      ..progress = progress
      ..direction = direction
      ..following = followsMotion(context);
  }
}

class _RenderEditPadding({
  required var double _start,
  required var double _editStart,
  required var double _end,
  required var double _editEnd,
  required var ValueListenable<double> _progress,
  required var TextDirection _direction,
}) extends RenderShiftedBox with RenderMotionFollowMixin {
  this : super(null) {
    _hear();
  }

  double get start => _start;
  set start(double value) {
    if (value == _start) return;
    _start = value;
    markNeedsLayout();
  }

  double get editStart => _editStart;
  set editStart(double value) {
    if (value == _editStart) return;
    _editStart = value;
    markNeedsLayout();
  }

  double get end => _end;
  set end(double value) {
    if (value == _end) return;
    _end = value;
    markNeedsLayout();
  }

  double get editEnd => _editEnd;
  set editEnd(double value) {
    if (value == _editEnd) return;
    _editEnd = value;
    markNeedsLayout();
  }

  ValueListenable<double> get progress => _progress;
  set progress(ValueListenable<double> value) {
    if (identical(value, _progress)) return;
    _progress = value;
    _hear();
    markNeedsLayout();
  }

  TextDirection get direction => _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  void _hear() => motionFollow.hear([(_progress, markNeedsLayout)]);

  EdgeInsets get _insets {
    final p = _progress.value;
    final start = lerpDouble(_start, _editStart, p)!;
    final end = lerpDouble(_end, _editEnd, p)!;
    return _direction == TextDirection.ltr
        ? EdgeInsets.only(left: start, right: end)
        : EdgeInsets.only(left: end, right: start);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      child?.getMinIntrinsicHeight(math.max(0, width - _insets.horizontal)) ??
      0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child?.getMaxIntrinsicHeight(math.max(0, width - _insets.horizontal)) ??
      0;

  @override
  double computeMinIntrinsicWidth(double height) =>
      (child?.getMinIntrinsicWidth(height) ?? 0) + _insets.horizontal;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(height) ?? 0) + _insets.horizontal;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final insets = _insets;
    final inner = child?.getDryLayout(constraints.deflate(insets)) ?? Size.zero;
    return constraints.constrain(
      Size(inner.width + insets.horizontal, inner.height),
    );
  }

  @override
  void performLayout() {
    final insets = _insets;
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size(insets.horizontal, 0));
      return;
    }
    child.layout(constraints.deflate(insets), parentUsesSize: true);
    (child.parentData! as BoxParentData).offset = Offset(insets.left, 0);
    size = constraints.constrain(
      Size(child.size.width + insets.horizontal, child.size.height),
    );
  }
}

/// A box that lays out a sliver at its whole length, as a list section
/// does in a column: no viewport, no scrolling of its own, every row built.
///
/// It has no intrinsic size and no dry layout, as a viewport has none: a
/// sliver lays out only at a scroll offset in a viewport's extent. Asking
/// asserts in debug and gets zero in release, as from a viewport.
class const _SliverBox({required Widget sliver})
    extends SingleChildRenderObjectWidget {
  this : super(child: sliver);

  @override
  _RenderSliverBox createRenderObject(BuildContext context) =>
      _RenderSliverBox(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderSliverBox renderObject) {
    renderObject.textDirection = Directionality.of(context);
  }
}

class _RenderSliverBox(var TextDirection _textDirection)
    extends RenderBox
    with RenderObjectWithChildMixin<RenderSliver> {
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! SliverPhysicalParentData) {
      child.parentData = SliverPhysicalParentData();
    }
  }

  static const _noIntrinsics =
      'A GlassListSection has no intrinsic size: its rows lay out as '
      'slivers, which have none. Give it a width, or use a '
      'GlassSliverListSection in a scroll view.';

  @override
  double computeMinIntrinsicWidth(double height) {
    assert(RenderObject.debugCheckingIntrinsics, _noIntrinsics);
    return 0;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    assert(RenderObject.debugCheckingIntrinsics, _noIntrinsics);
    return 0;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    assert(RenderObject.debugCheckingIntrinsics, _noIntrinsics);
    return 0;
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    assert(RenderObject.debugCheckingIntrinsics, _noIntrinsics);
    return 0;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    assert(
      debugCannotComputeDryLayout(reason: _noIntrinsics),
      _noIntrinsics,
    );
    return Size.zero;
  }

  @override
  void performLayout() {
    final sliver = child;
    if (sliver == null) {
      size = constraints.smallest;
      return;
    }
    sliver.layout(
      SliverConstraints(
        axisDirection: AxisDirection.down,
        growthDirection: GrowthDirection.forward,
        userScrollDirection: ScrollDirection.idle,
        scrollOffset: 0,
        precedingScrollExtent: 0,
        overlap: 0,
        remainingPaintExtent: double.infinity,
        crossAxisExtent: constraints.maxWidth,
        crossAxisDirection: _textDirection == TextDirection.ltr
            ? AxisDirection.right
            : AxisDirection.left,
        viewportMainAxisExtent: double.infinity,
        remainingCacheExtent: double.infinity,
        cacheOrigin: 0,
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(
      Size(constraints.maxWidth, sliver.geometry!.scrollExtent),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final sliver = child;
    if (sliver != null && sliver.geometry!.visible) {
      context.paintChild(sliver, offset);
    }
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {}

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final sliver = child;
    if (sliver == null) return false;
    return sliver.hitTest(
      SliverHitTestResult.wrap(result),
      mainAxisPosition: position.dy,
      crossAxisPosition: position.dx,
    );
  }
}

enum _CardSlot() {
  fill,
  rows,
}

/// The [rows] of a section over one [fill] of their card, in the card's
/// [corners]: the fill lies under every row the sliver shows, so the card
/// reads what lies under it once and not once a row.
class const _SliverCardFill({
  required final Widget fill,
  required final BorderRadius corners,
  required final Widget rows,
}) extends SlottedMultiChildRenderObjectWidget<_CardSlot, RenderObject> {
  @override
  Iterable<_CardSlot> get slots => _CardSlot.values;

  @override
  Widget childForSlot(_CardSlot slot) => switch (slot) {
    _CardSlot.fill => fill,
    _CardSlot.rows => rows,
  };

  @override
  _RenderSliverCardFill createRenderObject(BuildContext context) =>
      _RenderSliverCardFill(corners);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliverCardFill renderObject,
  ) {
    renderObject.corners = corners;
  }
}

class _RenderSliverCardFill(var BorderRadius _corners)
    extends RenderSliver
    with SlottedContainerRenderObjectMixin<_CardSlot, RenderObject> {
  BorderRadius get corners => _corners;
  set corners(BorderRadius value) {
    if (value == _corners) return;
    _corners = value;
    markNeedsPaint();
  }

  RenderBox? get _fill => childForSlot(_CardSlot.fill) as RenderBox?;
  RenderSliver? get _rows => childForSlot(_CardSlot.rows) as RenderSliver?;

  final _clip = LayerHandle<ClipRSuperellipseLayer>();

  @override
  void performLayout() {
    final rows = _rows;
    if (rows == null) {
      geometry = SliverGeometry.zero;
      return;
    }
    rows.layout(constraints, parentUsesSize: true);
    final laid = rows.geometry!;
    geometry = laid;
    if (laid.scrollOffsetCorrection != null) return;
    final cross = constraints.crossAxisExtent;
    _fill?.layout(
      BoxConstraints.tight(switch (constraints.axis) {
        Axis.vertical => Size(cross, laid.paintExtent),
        Axis.horizontal => Size(laid.paintExtent, cross),
      }),
    );
  }

  // The whole card where the sliver paints, the part scrolled away included.
  Rect get _card {
    final shown = geometry!.paintExtent;
    final length = _rows!.geometry!.scrollExtent;
    final scrolled = constraints.scrollOffset;
    final direction = applyGrowthDirectionToAxisDirection(
      constraints.axisDirection,
      constraints.growthDirection,
    );
    final start = axisDirectionIsReversed(direction)
        ? shown + scrolled - length
        : -scrolled;
    final cross = constraints.crossAxisExtent;
    return switch (constraints.axis) {
      Axis.vertical => Rect.fromLTWH(0, start, cross, length),
      Axis.horizontal => Rect.fromLTWH(start, 0, length, cross),
    };
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final rows = _rows;
    if (rows == null || !geometry!.visible) return;
    if (_fill case final fill?) {
      if (_corners == BorderRadius.zero) {
        _clip.layer = null;
        context.paintChild(fill, offset);
      } else {
        final card = _card;
        _clip.layer = context.pushClipRSuperellipse(
          fill.needsCompositing,
          offset,
          card,
          RSuperellipse.fromRectAndCorners(
            card,
            topLeft: _corners.topLeft,
            topRight: _corners.topRight,
            bottomLeft: _corners.bottomLeft,
            bottomRight: _corners.bottomRight,
          ),
          (context, offset) => context.paintChild(fill, offset),
          oldLayer: _clip.layer,
        );
      }
    }
    context.paintChild(rows, offset);
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) =>
      _rows?.hitTest(
        result,
        mainAxisPosition: mainAxisPosition,
        crossAxisPosition: crossAxisPosition,
      ) ??
      false;

  @override
  double childMainAxisPosition(RenderObject child) => 0;

  @override
  double childScrollOffset(RenderObject child) => 0;

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {}

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_rows case final rows?) visitor(rows);
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
