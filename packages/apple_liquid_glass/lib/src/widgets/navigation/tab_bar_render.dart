part of 'tab_bar.dart';

/// A tab's glyph, title and badge where UIKit places them, not as a column
/// or a row, at the distances [metrics] gives.
///
/// Under the glyph (a compact bar): the glyph's center at
/// [GlassTabBarMetrics.glyphCenter] and the title's bottom at
/// [GlassTabBarMetrics.titleBottom], so a title in a taller script grows
/// upward and moves nothing; the badge at its glyph's top trailing corner.
///
/// Beside the glyph (a wide bar): the glyph, [GlassTabBarMetrics.besideGap]
/// and the title centred in the button and on its middle line; the badge on
/// the title's trailing end, its top on the button's.
///
/// [morph] takes the title away by [titleGoneAt] as the bar turns into
/// its circle; without [titleGoneAt] the title stays, to go with the rest
/// of the bar's content. The selected tab's badge moves to its place on the
/// circle on the way.
class const _TabItem({
  required final ValueListenable<double>? morph,
  required final double? titleGoneAt,
  required final GlassTabBarMetrics metrics,
  required super.children,

  /// Whether the badge moves to its place on the minimized circle as the
  /// bar turns into it: on the selected tab's copy, which travels there.
  final bool circleBadge = false,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderTabItem createRenderObject(BuildContext context) => _RenderTabItem(
    morph,
    titleGoneAt,
    metrics,
    Directionality.of(context),
    circleBadge: circleBadge,
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, _RenderTabItem renderObject) {
    renderObject.morph = morph;
    renderObject.titleGoneAt = titleGoneAt;
    renderObject.circleBadge = circleBadge;
    renderObject.metrics = metrics;
    renderObject.direction = Directionality.of(context);
    renderObject.following = followsMotion(context);
  }
}

class _TabItemParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderTabItem(
  var ValueListenable<double>? _morph,
  var double? _titleGoneAt,
  var GlassTabBarMetrics _metrics,
  var TextDirection _direction, {
  var bool _circleBadge = false,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TabItemParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TabItemParentData>,
        RenderMotionFollowMixin {
  this {
    _hear();
  }

  final _titleFade = LayerHandle<OpacityLayer>();

  ValueListenable<double>? get morph => _morph;
  set morph(ValueListenable<double>? value) {
    if (identical(value, _morph)) return;
    _morph = value;
    _hear();
    markNeedsPaint();
  }

  void _hear() => motionFollow.hear([
    if (_morph case final morph?) (morph, markNeedsPaint),
  ]);

  bool get circleBadge => _circleBadge;
  set circleBadge(bool value) {
    if (value == _circleBadge) return;
    _circleBadge = value;
    markNeedsPaint();
  }

  double? get titleGoneAt => _titleGoneAt;
  set titleGoneAt(double? value) {
    if (value == _titleGoneAt) return;
    _titleGoneAt = value;
    markNeedsPaint();
  }

  GlassTabBarMetrics get metrics => _metrics;
  set metrics(GlassTabBarMetrics value) {
    if (value == _metrics) return;
    _metrics = value;
    markNeedsLayout();
  }

  TextDirection get direction => _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _glyph => firstChild!;
  RenderBox get _title => childAfter(_glyph)!;
  RenderBox? get _badge => childAfter(_title);

  bool get _rtl => _direction == TextDirection.rtl;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TabItemParentData) {
      child.parentData = _TabItemParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      computeMaxIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) {
    final glyph = _glyph.getMaxIntrinsicWidth(double.infinity);
    final title = _title.getMaxIntrinsicWidth(double.infinity);
    return _metrics.titlesBeside
        ? glyph + _metrics.besideGap + title
        : math.max(glyph, title);
  }

  @override
  double computeMinIntrinsicHeight(double width) => _metrics.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _metrics.height;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.constrain(
        Size(
          constraints.hasBoundedWidth
              ? constraints.maxWidth
              : computeMaxIntrinsicWidth(_metrics.height),
          _metrics.height,
        ),
      );

  void _place(RenderBox child, Offset offset) =>
      (child.parentData! as _TabItemParentData).offset = offset;

  Offset _at(RenderBox child) =>
      (child.parentData! as _TabItemParentData).offset;

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
    _glyph.layout(const BoxConstraints(), parentUsesSize: true);
    if (_metrics.titlesBeside) {
      _layOutBeside();
    } else {
      _layOutStacked();
    }
  }

  void _layOutStacked() {
    final glyph = _glyph.size;
    _place(
      _glyph,
      Offset(
        (size.width - glyph.width) / 2,
        _metrics.glyphCenter - glyph.height / 2,
      ),
    );
    _title.layout(
      BoxConstraints(
        maxWidth: math.max(0, size.width - TabBarLayout.titleMargin),
      ),
      parentUsesSize: true,
    );
    _place(
      _title,
      Offset(
        (size.width - _title.size.width) / 2,
        _metrics.titleBottom - _title.size.height,
      ),
    );
    final badge = _badge;
    if (badge == null) return;
    badge.layout(const BoxConstraints(), parentUsesSize: true);
    final at = _at(_glyph);
    _place(
      badge,
      Offset(
        _rtl
            ? at.dx + _metrics.badgeInset - badge.size.width
            : at.dx + glyph.width - _metrics.badgeInset,
        TabBarLayout.buttonInset + _metrics.badgeDrop,
      ),
    );
  }

  void _layOutBeside() {
    final glyph = _glyph.size;
    final outset = 2 * (_metrics.slotInset - TabBarLayout.buttonInset);
    _title.layout(
      BoxConstraints(
        maxWidth: math.max(
          0,
          size.width - outset - glyph.width - _metrics.besideGap,
        ),
      ),
      parentUsesSize: true,
    );
    final title = _title.size;
    final center = TabBarLayout.glyphCenterBeside(
      size.width,
      glyph.width + _metrics.besideGap + title.width,
      glyph.width,
      _metrics,
      textDirection: _direction,
    );
    final middle = size.height / 2;
    final glyphLeft = center - glyph.width / 2;
    final titleLeft = _rtl
        ? glyphLeft - _metrics.besideGap - title.width
        : glyphLeft + glyph.width + _metrics.besideGap;
    _place(_glyph, Offset(glyphLeft, middle - glyph.height / 2));
    _place(_title, Offset(titleLeft, middle - title.height / 2));
    final badge = _badge;
    if (badge == null) return;
    badge.layout(const BoxConstraints(), parentUsesSize: true);
    _place(
      badge,
      Offset(
        _rtl
            ? titleLeft + _metrics.besideBadgeOverlap - badge.size.width
            : titleLeft + title.width - _metrics.besideBadgeOverlap,
        TabBarLayout.buttonInset,
      ),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  // The selector's travel centers the minimized circle on the glyph at
  // [GlassTabBarMetrics.glyphCenter], so the badge's place there is the
  // glyph's, under the title or beside it.
  Offset _toCircle(RenderBox badge, double morph) {
    if (!_circleBadge || morph == 0) return Offset.zero;
    final glyph = _at(_glyph) & _glyph.size;
    final circle = Offset(
      _rtl
          ? glyph.left + _metrics.circleBadgeInset - badge.size.width
          : glyph.right - _metrics.circleBadgeInset,
      _metrics.glyphCenter -
          _metrics.minimizedSize / 2 +
          _metrics.circleBadgeDrop,
    );
    return (circle - _at(badge)) * morph.clamp(0.0, 1.0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(_glyph, offset + _at(_glyph));
    final title = offset + _at(_title);
    final morph = _morph?.value ?? 0;
    final goneAt = _titleGoneAt;
    final left = morph == 0 || goneAt == null ? 1.0 : 1 - morph / goneAt;
    if (left >= 1) {
      _titleFade.layer = null;
      context.paintChild(_title, title);
    } else if (left > 0) {
      _titleFade.layer = context.pushOpacity(
        title,
        Color.getAlphaFromOpacity(left),
        (context, offset) => context.paintChild(_title, offset),
        oldLayer: _titleFade.layer,
      );
    } else {
      _titleFade.layer = null;
    }
    if (_badge case final badge?) {
      context.paintChild(badge, offset + _at(badge) + _toCircle(badge, morph));
    }
  }

  @override
  void dispose() {
    _titleFade.layer = null;
    super.dispose();
  }
}

/// A tab's title squeezed into its room as iOS 27.2 squeezes it: drawn as
/// it is where it fits; else with each glyph 1.2 points closer, cut by an
/// ellipsis where even that is too wide; else with the least tightening
/// that fits, found by halving 0 to 1.2 down to a step of 1.2 / 64 and
/// keeping the last one tried, which may leave a title a hair too wide
/// (iOS 27.2 simulator). A width is measured rounded up to the display's
/// pixels. The tightening adds to the size's own tracking.
///
/// A `Text` with a plain string tightens: it is built again in its room
/// with the closer spacing; other titles stand as they are. The fit is kept
/// while the text, its layout style, the room and the display hold, so a
/// tab that rebuilds for a press or a selection measures nothing.
///
/// Fidelity. NEAR: CoreText's kern also turns pair kerning off, which the
/// tightening here leaves on.
class const _TabTitle({
  required final GlassTextScale scale,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_TabTitle> createState() => _TabTitleState();
}

class _TabTitleState() extends State<_TabTitle> {
  /// The most a title tightens each glyph, and the step the search for the
  /// least tightening that fits stops at.
  static const double _most = 1.2;
  static const double _step = _most / 64;

  ({
    String text,
    TextStyle style,
    TextDirection direction,
    double pixelRatio,
    GlassTextScale scale,
    double room,
    double tightening,
  })?
  _fit;

  @override
  Widget build(BuildContext context) {
    final label = widget.child;
    final data = label is Text ? label.data : null;
    if (label is! Text || data == null) return label;
    final traits = GlassTraits.of(context);
    final style = DefaultTextStyle.of(context).style.merge(label.style);
    final direction = Directionality.of(context);
    final pixelRatio = traits.viewPixelRatio;
    final measured = widget.scale
        .measure(data, style, textDirection: direction, maxLines: 1)
        .size;
    return _TitleSize(
      size: measured,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tightening = _tighteningFor(
            data,
            style,
            direction,
            pixelRatio,
            constraints.maxWidth,
          );
          if (tightening == 0) return label;
          final own = label.style ?? const TextStyle();
          return Text(
            data,
            key: label.key,
            style: own.copyWith(
              letterSpacing: (style.letterSpacing ?? 0) - tightening,
            ),
            strutStyle: label.strutStyle,
            textAlign: label.textAlign,
            textDirection: label.textDirection,
            locale: label.locale,
            softWrap: label.softWrap,
            overflow: label.overflow,
            maxLines: label.maxLines,
            semanticsLabel: label.semanticsLabel,
            textWidthBasis: label.textWidthBasis,
            textHeightBehavior: label.textHeightBehavior,
            selectionColor: label.selectionColor,
          );
        },
      ),
    );
  }

  double _tighteningFor(
    String text,
    TextStyle style,
    TextDirection direction,
    double pixelRatio,
    double room,
  ) {
    final fit = _fit;
    if (fit != null &&
        fit.text == text &&
        fit.style.compareTo(style) != RenderComparison.layout &&
        fit.direction == direction &&
        fit.pixelRatio == pixelRatio &&
        fit.scale == widget.scale &&
        fit.room == room) {
      return fit.tightening;
    }
    double width(double tightening) {
      final measured = widget.scale
          .measure(
            text,
            style.copyWith(
              letterSpacing: (style.letterSpacing ?? 0) - tightening,
            ),
            textDirection: direction,
            maxLines: 1,
          )
          .size
          .width;
      return (measured * pixelRatio - 1e-6).ceilToDouble() / pixelRatio;
    }

    final tightening = switch (room) {
      _ when room >= width(0) => 0.0,
      _ when width(_most) >= room => _most,
      _ => _search(width, room),
    };
    _fit = (
      text: text,
      style: style,
      direction: direction,
      pixelRatio: pixelRatio,
      scale: widget.scale,
      room: room,
      tightening: tightening,
    );
    return tightening;
  }

  static double _search(double Function(double) width, double room) {
    var low = 0.0;
    var high = _most;
    var tried = 0.0;
    while (high - low > _step) {
      tried = (low + high) / 2;
      final measured = width(tried);
      if (measured > room) {
        low = tried;
      } else if (measured < room) {
        high = tried;
      } else {
        break;
      }
    }
    return tried;
  }
}

/// Answers a row's question about a title's own size with the size of its
/// text set untightened, where the title lays out in a builder that cannot.
class const _TitleSize({required final Size size, required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderTitleSize createRenderObject(BuildContext context) =>
      _RenderTitleSize(size);

  @override
  void updateRenderObject(BuildContext context, _RenderTitleSize renderObject) {
    renderObject.textSize = size;
  }
}

class _RenderTitleSize(var Size _size) extends RenderProxyBox {
  Size get textSize => _size;
  set textSize(Size value) {
    if (value == _size) return;
    _size = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _size.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _size.width;

  @override
  double computeMinIntrinsicHeight(double width) => _size.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _size.height;
}
