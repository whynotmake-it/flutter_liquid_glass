part of 'package:apple_liquid_glass/src/raw/swipe_actions.dart';

/// The row and its actions: the row laid out in full and drawn moved by the
/// offset, over the swiped color and the reveal color, and the actions of
/// the open side at the widths and places [SwipeActionsMotion] gives them.
class const _Swipe({
  required final SwipeActionsMotion motion,
  required final MotionSelection<double> offset,
  required final MotionSelection<double> appear,
  required final bool rtl,
  required final int trailingCount,
  required final _CompactSides compact,
  required final Color? swipedColor,
  required final Color? revealColor,
  required super.children,
  super.key,
}) extends MultiChildRenderObjectWidget {
  @override
  MultiChildRenderObjectElement createElement() => _SwipeElement(this);

  @override
  _RenderSwipe createRenderObject(BuildContext context) => _RenderSwipe(
    motion: motion,
    offset: offset,
    appear: appear,
    rtl: rtl,
    trailingCount: trailingCount,
    compact: compact,
    swipedColor: swipedColor,
    revealColor: revealColor,
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, _RenderSwipe renderObject) {
    renderObject
      ..motion = motion
      ..offset = offset
      ..appear = appear
      ..rtl = rtl
      ..trailingCount = trailingCount
      ..compact = compact
      ..swipedColor = swipedColor
      ..revealColor = revealColor
      ..following = followsMotion(context);
  }
}

// The actions of a closed row are not drawn; like an IndexedStack's
// hidden children, they are offstage to finders.
class _SwipeElement(_Swipe super.widget) extends MultiChildRenderObjectElement {
  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    final swipe = renderObject as _RenderSwipe;
    var index = 0;
    for (final child in children) {
      if (index == 0 || swipe.showsChild(index - 1)) visitor(child);
      index++;
    }
  }
}

class _SwipeParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderSwipe({
  required var SwipeActionsMotion motion,
  required var MotionSelection<double> _offset,
  required var MotionSelection<double> _appear,
  required var bool _rtl,
  required var int _trailingCount,

  /// Which sides' actions stand as narrow as they go; this object writes
  /// it as it lays out.
  required var _CompactSides compact,
  required var Color? _swipedColor,
  required var Color? _revealColor,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SwipeParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SwipeParentData>,
        RenderMotionFollowMixin {
  this {
    _hear();
  }

  /// How much shorter than the strip a button's room stands, and how far
  /// the strip its buttons center on stands in from the row's top and
  /// bottom (swipe actions passport: in a table row 53 tall the strip is 52
  /// from 0.67 down, its buttons 44 tall, 4 below its top).
  static const double _roomInset = 8;
  static const double _stripTop = 0.67;
  static const double _stripBottom = 0.33;

  double get _strip => size.height - _stripTop - _stripBottom;

  double get _room => math.max(0, _strip - _roomInset);

  MotionSelection<double> get offset => _offset;
  set offset(MotionSelection<double> value) {
    if (identical(value, _offset)) return;
    _offset = value;
    _hear();
    markNeedsLayout();
  }

  MotionSelection<double> get appear => _appear;
  set appear(MotionSelection<double> value) {
    if (identical(value, _appear)) return;
    _appear = value;
    _hear();
    markNeedsPaint();
  }

  bool get rtl => _rtl;
  set rtl(bool value) {
    if (value == _rtl) return;
    _rtl = value;
    markNeedsLayout();
  }

  int get trailingCount => _trailingCount;
  set trailingCount(int value) {
    if (value == _trailingCount) return;
    _trailingCount = value;
    markNeedsLayout();
  }

  Color? get swipedColor => _swipedColor;
  set swipedColor(Color? value) {
    if (value == _swipedColor) return;
    _swipedColor = value;
    markNeedsPaint();
  }

  Color? get revealColor => _revealColor;
  set revealColor(Color? value) {
    if (value == _revealColor) return;
    _revealColor = value;
    markNeedsPaint();
  }

  RenderBox get _row => firstChild!;

  List<RenderBox> get _actions {
    final actions = <RenderBox>[];
    var child = childAfter(_row);
    while (child != null) {
      actions.add(child);
      child = childAfter(child);
    }
    return actions;
  }

  void _hear() => motionFollow.hear([
    (_offset, markNeedsLayout),
    (_appear, markNeedsPaint),
  ]);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SwipeParentData) {
      child.parentData = _SwipeParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _row.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _row.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _row.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _row.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _row.getDryLayout(constraints);

  /// Where the row is moved: positive toward the right.
  double get _shift => _rtl ? -_offset.value : _offset.value;

  // Each action's rect at the last layout, or null for one not shown.
  final List<Rect?> _rects = [];

  /// Whether action child [index] (trailing first, then leading) shows.
  bool showsChild(int index) => index < _rects.length && _rects[index] != null;

  /// Where the shown action [index] of a side stands, or null.
  Rect? actionRect(int index, {required bool leading}) {
    final at = leading ? _trailingCount + index : index;
    return at < _rects.length ? _rects[at] : null;
  }

  @override
  void performLayout() {
    _row.layout(constraints, parentUsesSize: true);
    size = _row.size;
    final actions = _actions;
    final room = _room;
    final trailingSide = _widths(actions.take(_trailingCount).toList(), room);
    final leadingSide = _widths(actions.skip(_trailingCount).toList(), room);
    if (compact.trailing.value != trailingSide.compact ||
        compact.leading.value != leadingSide.compact) {
      // The looks read it as they lay out, below.
      invokeLayoutCallback<BoxConstraints>((_) {
        compact.trailing.value = trailingSide.compact;
        compact.leading.value = leadingSide.compact;
      });
    }
    motion
      ..rowWidth = size.width
      ..trailingButtons = trailingSide.widths
      ..leadingButtons = leadingSide.widths;
    final value = _offset.value;
    final pull = value.abs();
    final side = value > 0 ? GlassSwipeSide.leading : GlassSwipeSide.trailing;
    _rects
      ..clear()
      ..addAll(List<Rect?>.filled(actions.length, null));
    for (final (i, box) in actions.indexed) {
      final ofLeading = i >= _trailingCount;
      final index = ofLeading ? i - _trailingCount : i;
      final shown = pull > 0 && ofLeading == (side == GlassSwipeSide.leading);
      final width = shown
          ? motion.buttonWidth(index, side: side, pull: pull)
          : 0.0;
      box.layout(
        BoxConstraints.tightFor(width: width, height: room),
        parentUsesSize: true,
      );
      if (!shown || width <= 0) continue;
      _rects[i] = _place(index, width, side: side, pull: pull);
    }
  }

  // UIKit's widths for one side's actions: all as wide as the widest where
  // the row holds them so, else each as wide as its own where the row holds
  // that, else each as narrow as it goes.
  ({List<double> widths, bool compact}) _widths(
    List<RenderBox> side,
    double height,
  ) {
    if (side.isEmpty) return (widths: const [], compact: false);
    final room = size.width - SwipeActionsMotion.gap * (side.length + 1);
    final own = [for (final box in side) box.getMaxIntrinsicWidth(height)];
    final widest = own.reduce(math.max);
    if (widest * side.length <= room) {
      return (widths: List.filled(side.length, widest), compact: false);
    }
    if (own.fold<double>(0, (sum, w) => sum + w) <= room) {
      return (widths: own, compact: false);
    }
    return (
      widths: [for (final box in side) box.getMinIntrinsicWidth(height)],
      compact: true,
    );
  }

  // A shown button's rect: the side's buttons laid from the row's edge
  // inward, each centered in its slot of the opened strip.
  Rect _place(
    int index,
    double width, {
    required GlassSwipeSide side,
    required double pull,
  }) {
    final gap = motion.gapAt(side: side, pull: pull);
    var from = gap;
    for (var j = 0; j < index; j++) {
      final w = motion.buttonWidth(j, side: side, pull: pull);
      from += math.max(w, motion.wholeWidth(j, side: side)) + gap;
    }
    final slot = math.max(width, motion.wholeWidth(index, side: side));
    // Distance from the row's edge to the slot's center, along the row.
    final center = from + slot / 2;
    final edgeRight = (side == GlassSwipeSide.leading) == _rtl;
    final x = edgeRight ? size.width - center : center;
    return Rect.fromCenter(
      center: Offset(x, _stripTop + _strip / 2),
      width: width,
      height: _room,
    );
  }

  bool get _open => _offset.value != 0;

  /// Whether a touch at [position] is a tap that closes the row: the row is
  /// open and the touch is away from its actions.
  bool closesAt(Offset position) =>
      _open && !_rects.any((rect) => rect != null && rect.contains(position));

  @override
  bool hitTestSelf(Offset position) => _open;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (!_open) return _row.hitTest(result, position: position);
    final actions = _actions;
    for (final (i, box) in actions.indexed) {
      final rect = _rects[i];
      if (rect == null || !rect.contains(position)) continue;
      return result.addWithPaintOffset(
        offset: rect.topLeft,
        position: position,
        hitTest: (result, local) => box.hitTest(result, position: local),
      );
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final shift = _shift;
    if (shift == 0) {
      context.paintChild(_row, offset);
      return;
    }
    context.pushClipRect(needsCompositing, offset, Offset.zero & size, (
      context,
      offset,
    ) {
      if (_revealColor case final reveal?) {
        context.canvas.drawRect(offset & size, Paint()..color = reveal);
      }
      final scale = motion.held ? 1.0 : _appear.value;
      for (final (i, box)
          in scale <= 0 ? const <(int, RenderBox)>[] : _actions.indexed) {
        final rect = _rects[i];
        if (rect == null) continue;
        final at = offset + rect.topLeft;
        if (scale == 1) {
          context.paintChild(box, at);
          continue;
        }
        final center = rect.center;
        final transform = Matrix4.identity()
          ..translateByDouble(center.dx, center.dy, 0, 1)
          ..scaleByDouble(scale, scale, 1, 1)
          ..translateByDouble(-center.dx, -center.dy, 0, 1);
        context.pushOpacity(
          offset,
          (scale.clamp(0.0, 1.0) * 255).round(),
          (context, offset) => context.pushTransform(
            needsCompositing,
            offset,
            transform,
            (context, offset) => context.paintChild(box, offset + rect.topLeft),
          ),
        );
      }
      if (_swipedColor case final swiped?) {
        final body = (offset + Offset(shift, 0)) & size;
        final round = Radius.circular(size.height / 2);
        final towardRight = shift < 0;
        context.canvas.drawRRect(
          RRect.fromRectAndCorners(
            body,
            topRight: towardRight ? round : Radius.zero,
            bottomRight: towardRight ? round : Radius.zero,
            topLeft: towardRight ? Radius.zero : round,
            bottomLeft: towardRight ? Radius.zero : round,
          ),
          Paint()..color = swiped,
        );
      }
      context.paintChild(_row, offset + Offset(shift, 0));
    });
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (identical(child, _row)) {
      transform.translateByDouble(_shift, 0, 0, 1);
      return;
    }
    final i = _actions.indexOf(child);
    final rect = i < 0 || i >= _rects.length ? null : _rects[i];
    if (rect != null) transform.translateByDouble(rect.left, rect.top, 0, 1);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => visitor(_row);
}
