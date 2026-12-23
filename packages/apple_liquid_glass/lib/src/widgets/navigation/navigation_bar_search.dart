import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_field.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/search_host.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A search field stacked under the navigation bar's titles: folded away
/// by the content's scroll, presented under the status bar while focused,
/// ended by its close button.
@internal
class const StackedSearch({
  required final Widget field,
  // Whether a container gave [field] (GlassSearchSupplement): its search
  // controller says that the page shows, so it only ends the search.
  required final bool supplied,
  // How far the content has scrolled from its start.
  required final ValueListenable<double> offset,
  // How far the field rises to sit under the status bar.
  required final double travel,
  // The page's lift, which this search writes.
  required final ValueNotifier<double>? lift,
  // The navigation bar's fade, which this search drives.
  required final MotionValue<double> fade,
  super.key,
}) extends StatefulWidget {
  @override
  State<StackedSearch> createState() => _StackedSearchState();
}

class _StackedSearchState() extends State<StackedSearch> with SearchLaw {
  late final MotionClock _clock;
  late final _motion = StackedSearchMotion(
    barFade: widget.fade,
    clock: _clock,
  );
  MotionValue<double> get _shown => _motion.shown;
  MotionValue<double> get _glass => _motion.glass;

  double get _now => _clock.now;

  @override
  bool get followsKeyboard => false;

  @override
  void initState() {
    super.initState();
    _clock = MotionClockScope.of(context);
    _shown.addListener(_lifted);
  }

  @override
  void didUpdateWidget(StackedSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.travel != oldWidget.travel ||
        !identical(widget.lift, oldWidget.lift)) {
      _lifted();
    }
  }

  @override
  void dispose() {
    _shown.removeListener(_lifted);
    widget.lift?.value = 0;
    widget.fade.snap(_now, 1);
    super.dispose();
  }

  void _lifted() => widget.lift?.value = -widget.travel * _shown.value;

  @override
  void begin(double t, {required double keyboard}) => _motion.present(t);

  @override
  void end(double t) => _motion.dismiss(t);

  GlassSearchController? get _controller => switch (widget.field) {
    GlassSearchField(:final GlassSearchController controller) => controller,
    _ => null,
  };

  @override
  Widget build(BuildContext context) => SizedBox(
    height: StackedSearchMetrics.addedHeight,
    child: SearchHost(
      law: this,
      field: widget.field,
      controller: widget.supplied ? null : _controller,
      closedBy: widget.supplied ? _controller : null,
      fieldHeight: StackedSearchMetrics.fieldHeight,
      fieldGlass: _glass,
      builder: (context, parts) => _StackedLayout(
        side: BarRoom.navigationMarginOf(context),
        shown: _shown,
        glass: _glass,
        offset: widget.offset,
        fill: GlassDynamicColor.resolve(
          GlassColors.tertiarySystemFill,
          context,
        ),
        children: [parts.field, parts.close],
      ),
    ),
  );
}

/// The measured layout of a navigation bar's stacked search field.
@internal
abstract final class StackedSearchMetrics() {
  /// The height of a stacked field, at rest and presented.
  ///
  /// Measured on the iOS 27.0 simulator (search passport, "Stacked field").
  static const double fieldHeight = 44;

  /// The space between the field and the content below it.
  ///
  /// Measured on the iOS 27.0 simulator (search passport, "Stacked field").
  static const double bottomGap = 10;

  /// The height a stacked search field adds under a navigation bar's
  /// titles: the field and the space below it.
  static const double addedHeight = fieldHeight + bottomGap;

  /// The space between the presented field and its close button.
  ///
  /// Measured on the iOS 27.0 simulator (search passport, "Stacked field").
  static const double closeGap = 10;

  /// The share of the field's fold at which its text is gone.
  ///
  /// Measured (search passport, "Scroll-fold curve & transition timings").
  static const double textGone = 0.2;

  /// The share of the field's fold at which its fill starts to fade, and the
  /// share over which it does.
  ///
  /// Measured (search passport, "Scroll-fold curve & transition timings").
  static const double fillFadeStart = 0.8;

  /// See [fillFadeStart].
  static const double fillFade = 0.15;
}

class const _StackedLayout({
  required final double side,
  required final ValueListenable<double> shown,
  required final ValueListenable<double> glass,
  required final ValueListenable<double> offset,
  required final Color fill,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderStackedLayout createRenderObject(BuildContext context) =>
      _RenderStackedLayout(
        side: side,
        shown: shown,
        glass: glass,
        offset: offset,
        fill: fill,
        rtl: context.isRightToLeft,
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderStackedLayout renderObject,
  ) {
    renderObject.side = side;
    renderObject.fill = fill;
    renderObject.rtl = context.isRightToLeft;
    renderObject.following = followsMotion(context);
  }
}

class _StackedData() extends ContainerBoxParentData<RenderBox> {}

/// Lays the field out as wide as the presentation leaves it and paints it
/// folded by the scroll, over its plain fill, with the close button
/// arriving beside it; nothing builds per frame.
class _RenderStackedLayout({
  required var double _side,
  required final ValueListenable<double> shown,
  required final ValueListenable<double> glass,
  required final ValueListenable<double> _offset,
  required var Color _fill,
  required var bool _rtl,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _StackedData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _StackedData>,
        RenderMotionFollowMixin {
  this {
    motionFollow.hear([
      (shown, markNeedsLayout),
      (glass, markNeedsPaint),
      (_offset, markNeedsPaint),
    ]);
  }

  final _layers = LayerHandle<OpacityLayer>();
  final _clip = LayerHandle<ClipRRectLayer>();
  final _closeLayer = LayerHandle<OpacityLayer>();

  Color get fill => _fill;
  set fill(Color value) {
    if (value == _fill) return;
    _fill = value;
    markNeedsPaint();
  }

  bool get rtl => _rtl;
  set rtl(bool value) {
    if (value == _rtl) return;
    _rtl = value;
    markNeedsLayout();
  }

  // The space between the sides and the field.
  double get side => _side;
  set side(double value) {
    if (value == _side) return;
    _side = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _StackedData) child.parentData = _StackedData();
  }

  @override
  void dispose() {
    _layers.layer = null;
    _clip.layer = null;
    _closeLayer.layer = null;
    super.dispose();
  }

  double get _shown => shown.value.clamp(0.0, 1.0);

  // How far the field has folded, 0 to its height; a presented field does
  // not fold.
  double get _fold =>
      _offset.value.clamp(0.0, StackedSearchMetrics.fieldHeight) * (1 - _shown);

  double get _pull => math.max(0, -_offset.value);

  Rect get _field {
    final side = _side;
    const h = StackedSearchMetrics.fieldHeight;
    final width =
        size.width -
        2 * side -
        (h + StackedSearchMetrics.closeGap) * shown.value;
    final left = _rtl ? size.width - side - width : side;
    return Rect.fromLTWH(left, 0, math.max(0, width), h);
  }

  // The close button stands at its place from the start, rising with the
  // field and fading in as it rises (device recording: x fixed at 342 on a
  // 402 point phone, alpha the share of the rise).
  Rect get _close {
    final side = _side;
    const h = StackedSearchMetrics.fieldHeight;
    final left = _rtl ? side : size.width - side - h;
    return Rect.fromLTWH(left, 0, h, h);
  }

  @override
  void performLayout() {
    size = constraints.constrain(
      Size(constraints.maxWidth, StackedSearchMetrics.addedHeight),
    );
    final field = firstChild!;
    final close = childAfter(field)!;
    field.layout(BoxConstraints.tight(_field.size));
    close.layout(BoxConstraints.tight(_close.size));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final field = firstChild!;
    final close = childAfter(field)!;
    final down = Offset(0, _pull);
    if (_shown > 0.5) {
      final at = _close.topLeft + down;
      if (result.addWithPaintOffset(
        offset: at,
        position: position,
        hitTest: (result, local) => close.hitTest(result, position: local),
      )) {
        return true;
      }
    }
    if (_fold / StackedSearchMetrics.fieldHeight >= 0.5) return false;
    final at = _field.topLeft + down;
    return result.addWithPaintOffset(
      offset: at,
      position: position,
      hitTest: (result, local) => field.hitTest(result, position: local),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = (identical(child, firstChild) ? _field : _close).topLeft;
    transform.translateByDouble(at.dx, at.dy + _pull, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final field = firstChild!;
    final close = childAfter(field)!;
    final rest = _field.shift(offset + Offset(0, _pull));
    final fold = _fold;
    final r = fold / StackedSearchMetrics.fieldHeight;
    final body = Rect.fromLTWH(
      rest.left,
      rest.top,
      rest.width,
      rest.height - fold,
    );
    final capsule = RRect.fromRectAndRadius(
      body,
      Radius.circular(body.height / 2),
    );
    final fillShown =
        (1 - glass.value.clamp(0.0, 1.0)) *
        (1 -
            ((r - StackedSearchMetrics.fillFadeStart) /
                    StackedSearchMetrics.fillFade)
                .clamp(0.0, 1.0));
    if (fillShown > 0 && body.height > 0) {
      final paint = Paint();
      paint.color = _fill.withValues(alpha: _fill.a * fillShown);
      context.canvas.drawRRect(capsule, paint);
    }
    final text = 1 - (r / StackedSearchMetrics.textGone).clamp(0.0, 1.0);
    if (text <= 0) {
      _layers.layer = null;
      _clip.layer = null;
    } else {
      void drawField(PaintingContext context, Offset at) =>
          context.paintChild(field, at);
      void clipped(PaintingContext context, Offset at) {
        if (fold <= 0) {
          _clip.layer = null;
          drawField(context, at);
          return;
        }
        _clip.layer = context.pushClipRRect(
          needsCompositing,
          at,
          Offset.zero & body.size,
          RRect.fromRectAndRadius(
            Offset.zero & body.size,
            Radius.circular(body.height / 2),
          ),
          drawField,
          oldLayer: _clip.layer,
        );
      }

      if (text >= 1) {
        _layers.layer = null;
        clipped(context, rest.topLeft);
      } else {
        _layers.layer = context.pushOpacity(
          rest.topLeft,
          (text * 255).round(),
          clipped,
          oldLayer: _layers.layer,
        );
      }
    }
    final present = _shown;
    if (present <= 0.001) {
      _closeLayer.layer = null;
      return;
    }
    _closeLayer.layer = context.pushOpacity(
      _close.shift(offset + Offset(0, _pull)).topLeft,
      (present * 255).round(),
      (context, at) => context.paintChild(close, at),
      oldLayer: _closeLayer.layer,
    );
  }

  @override
  bool get alwaysNeedsCompositing => true;
}
