import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/motion_laws/popover_motion.dart'
    show PopoverTuning;
import 'package:apple_liquid_glass/src/raw/anchor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassPopoverArrowDirection;
export 'package:apple_liquid_glass/motion_laws.dart'
    show PopoverMotion, PopoverShape;

/// Builds a popover's glass from [GlassPopoverDetails].
typedef GlassPopoverGlassBuilder = Widget Function(
  BuildContext context,
  GlassPopoverDetails details,
);

/// What a [RawGlassPopover] gives the builder of its glass.
@immutable
final class const GlassPopoverDetails({
  /// The outline of the popover's content and arrow as one body, in the
  /// glass's box, which is the shape's [PopoverShape.bounds] in size.
  required final PopoverShape shape,

  /// How present the popover is: 0 before it shows and once it has gone.
  required final MotionSelection<double> opacity,
}) {
  /// Details of a popover of [shape] at [opacity].
  this;
}

/// The core of an iOS 27 popover: lays out [child] next to its [anchor] as
/// UIKit places a popover, joins an arrow to it, and draws the glass
/// [glassBuilder] builds under it, both growing out of the arrow's tip as
/// [motion] runs.
///
/// UIKit: `UIPopoverPresentationController`'s layout. Flutter: none.
///
/// The content takes its own size, at most [maxWidth] across and the room
/// between the safe area above and the keyboard or the safe area below;
/// along a side where it takes all the room it is offered, as a list does,
/// it takes [defaultContentSize] there instead, within that room. The
/// popover places it above, below, after or before the anchor, among
/// [permittedArrowDirections], 10 points and [margin] in from the sides
/// ([placePopover]); with [canOverlapAnchor] a popover no side holds keeps
/// its size over the anchor. On a view a hinge splits it stays on the part
/// nearest the anchor.
///
/// It follows the anchor: in every frame after layout it reads where the
/// anchor is ([GlassAnchor.locate]) and, where that moved, places the
/// popover again before the frame paints. An anchor that leaves keeps the
/// popover where it was.
///
/// The content is clipped to the popover's body, the shape the glass
/// draws. Neither paints nor takes touches while [motion]'s opacity is 0.
///
/// A core has no look of its own: [glassBuilder] draws the glass from the
/// popover's shape, and the content's look is [child]'s.
///
/// See also:
///
///  * `showGlassPopover`, the popover on this core.
///  * [GlassAnchor], where it points.
///  * [PopoverMotion], the motion it runs on.
class const RawGlassPopover({
  /// Where the popover points.
  required final GlassAnchor anchor,

  /// The popover's motion: its scale about the arrow's tip and its
  /// opacity.
  required final PopoverMotion motion,

  /// Builds the popover's glass.
  required final GlassPopoverGlassBuilder glassBuilder,

  /// The popover's content.
  required final Widget child,

  /// The sides of the anchor the popover may sit on, as the arrow points
  /// from them.
  final Set<GlassPopoverArrowDirection> permittedArrowDirections =
      GlassPopoverArrowDirection.any,

  /// Whether a popover no side holds keeps its size over the anchor rather
  /// than being squeezed beside or below it (UIKit
  /// `canOverlapSourceViewRect`).
  final bool canOverlapAnchor = false,

  /// The widest the content may be, or null for the popover's box less 10
  /// points and [margin] a side.
  final double? maxWidth,

  /// The size of the content along a side where it takes all the room it
  /// is offered, however much, or null to lay it out within the room alone.
  ///
  /// UIKit's default, 320 by 480 points, by default: a content of its own
  /// size along a side keeps it, at most [PopoverMotion.maxContentExtent].
  final Size? defaultContentSize = PopoverMotion.defaultContentSize,

  /// How much further in from the box's sides the popover keeps, past the
  /// 10 points it always keeps, the safe area and the keyboard (UIKit
  /// `popoverLayoutMargins`).
  final EdgeInsets margin = EdgeInsets.zero,
  super.key,
}) extends StatefulWidget {
  /// A popover pointing at [anchor] with [child] in it.
  this;

  @override
  State<RawGlassPopover> createState() => _RawGlassPopoverState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<GlassAnchor>('anchor', anchor))
      ..add(DiagnosticsProperty<PopoverMotion>('motion', motion))
      ..add(
        IterableProperty<GlassPopoverArrowDirection>(
          'permittedArrowDirections',
          permittedArrowDirections,
        ),
      )
      ..add(
        FlagProperty(
          'canOverlapAnchor',
          value: canOverlapAnchor,
          ifTrue: 'canOverlapAnchor',
        ),
      )
      ..add(DoubleProperty('maxWidth', maxWidth, defaultValue: null))
      ..add(
        DiagnosticsProperty<Size>(
          'defaultContentSize',
          defaultContentSize,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsets>(
          'margin',
          margin,
          defaultValue: EdgeInsets.zero,
        ),
      );
  }
}

class _RawGlassPopoverState() extends State<RawGlassPopover> {
  late MotionSelection<double> _scale;
  late MotionSelection<double> _opacity;

  @override
  void initState() {
    super.initState();
    _select();
  }

  @override
  void didUpdateWidget(RawGlassPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.motion, widget.motion)) _select();
  }

  void _select() {
    _scale = widget.motion.select((m) => m.pose.scale);
    _opacity = widget.motion.select((m) => m.opacity);
  }

  @override
  Widget build(BuildContext context) => _PopoverLayout(
    anchor: widget.anchor,
    scale: _scale,
    opacity: _opacity,
    maxWidth: widget.maxWidth,
    defaultContentSize: widget.defaultContentSize,
    padding: GlassInsets.paddingAboveKeyboardOf(context),
    margin: widget.margin,
    displayFeatures: MediaQuery.displayFeaturesOf(context),
    textDirection: Directionality.of(context),
    permittedArrowDirections: widget.permittedArrowDirections,
    canOverlapAnchor: widget.canOverlapAnchor,
    glass: LayoutBuilder(
      builder: (context, box) => widget.glassBuilder(
        context,
        GlassPopoverDetails(
          shape: (box as _PopoverConstraints).shape,
          opacity: _opacity,
        ),
      ),
    ),
    card: widget.child,
  );
}

class const _PopoverLayout._({
  required final GlassAnchor anchor,
  required final ValueListenable<double> scale,
  required final ValueListenable<double> opacity,
  required final double? maxWidth,
  required final Size? defaultContentSize,
  required final EdgeInsets padding,
  required final EdgeInsets margin,
  required final List<DisplayFeature> displayFeatures,
  required final TextDirection textDirection,
  required final Set<GlassPopoverArrowDirection> permittedArrowDirections,
  required final bool canOverlapAnchor,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  factory _PopoverLayout({
    required GlassAnchor anchor,
    required ValueListenable<double> scale,
    required ValueListenable<double> opacity,
    required double? maxWidth,
    required Size? defaultContentSize,
    required EdgeInsets padding,
    required EdgeInsets margin,
    required List<DisplayFeature> displayFeatures,
    required TextDirection textDirection,
    required Set<GlassPopoverArrowDirection> permittedArrowDirections,
    required bool canOverlapAnchor,
    required Widget glass,
    required Widget card,
  }) => _PopoverLayout._(
    anchor: anchor,
    scale: scale,
    opacity: opacity,
    maxWidth: maxWidth,
    defaultContentSize: defaultContentSize,
    padding: padding,
    margin: margin,
    displayFeatures: displayFeatures,
    textDirection: textDirection,
    permittedArrowDirections: permittedArrowDirections,
    canOverlapAnchor: canOverlapAnchor,
    children: [glass, card],
  );

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPopover(
    anchor: anchor,
    scale: scale,
    opacity: opacity,
    maxWidth: maxWidth,
    defaultContentSize: defaultContentSize,
    padding: padding,
    margin: margin,
    displayFeatures: displayFeatures,
    textDirection: textDirection,
    permittedArrowDirections: permittedArrowDirections,
    canOverlapAnchor: canOverlapAnchor,
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderPopover)
      ..update(
        anchor: anchor,
        maxWidth: maxWidth,
        defaultContentSize: defaultContentSize,
        padding: padding,
        margin: margin,
        displayFeatures: displayFeatures,
        textDirection: textDirection,
        permittedArrowDirections: permittedArrowDirections,
        canOverlapAnchor: canOverlapAnchor,
      )
      ..following = followsMotion(context);
  }
}

class _PopoverConstraints(final PopoverShape shape) extends BoxConstraints {
  this : super.tight(shape.bounds.size);

  @override
  bool operator ==(Object other) =>
      other is _PopoverConstraints && other.shape == shape;

  @override
  int get hashCode => shape.hashCode;
}

class _PopoverParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderPopover({
  required var GlassAnchor _anchor,
  // The state's selections, which live as long as the state.
  required final ValueListenable<double> scale,
  required final ValueListenable<double> opacity,
  required var double? _maxWidth,
  required var Size? _defaultContentSize,
  required var EdgeInsets _padding,
  required var EdgeInsets _margin,
  required var List<DisplayFeature> _displayFeatures,
  required var TextDirection _textDirection,
  required var Set<GlassPopoverArrowDirection> _permittedArrowDirections,
  required var bool _canOverlapAnchor,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PopoverParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PopoverParentData>,
        MotionResolveHost,
        RenderMotionFollowMixin {
  this {
    motionFollow.hear([(scale, _scaled), (opacity, markNeedsPaint)]);
  }

  void update({
    required GlassAnchor anchor,
    required double? maxWidth,
    required Size? defaultContentSize,
    required EdgeInsets padding,
    required EdgeInsets margin,
    required List<DisplayFeature> displayFeatures,
    required TextDirection textDirection,
    required Set<GlassPopoverArrowDirection> permittedArrowDirections,
    required bool canOverlapAnchor,
  }) {
    if (anchor != _anchor) {
      _anchor = anchor;
      _located = null;
      _center = null;
      markNeedsLayout();
    }
    if (maxWidth == _maxWidth &&
        defaultContentSize == _defaultContentSize &&
        padding == _padding &&
        margin == _margin &&
        listEquals(displayFeatures, _displayFeatures) &&
        textDirection == _textDirection &&
        setEquals(permittedArrowDirections, _permittedArrowDirections) &&
        canOverlapAnchor == _canOverlapAnchor) {
      return;
    }
    _maxWidth = maxWidth;
    _defaultContentSize = defaultContentSize;
    _padding = padding;
    _margin = margin;
    _displayFeatures = displayFeatures;
    _textDirection = textDirection;
    _permittedArrowDirections = permittedArrowDirections;
    _canOverlapAnchor = canOverlapAnchor;
    markNeedsLayout();
  }

  // Where the anchor was found, in the popover's own coordinates, and its
  // center in global ones, which a hinge's parts are measured in.
  Rect? _located;
  Offset? _center;

  PopoverPlacement? _placement;
  PopoverShape? _shape;
  late Path _cardClip;
  final _glassLayer = LayerHandle<TransformLayer>();
  final _cardLayer = LayerHandle<TransformLayer>();
  final _clipLayer = LayerHandle<ClipPathLayer>();

  RenderBox get _glass => firstChild!;
  RenderBox get _card => lastChild!;

  bool get _shown => opacity.value > 0 && _placement != null;

  // The content's semantics take the popover's scale.
  void _scaled() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  // Every frame of the motion repaints the popover alone.
  @override
  bool get isRepaintBoundary => true;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PopoverParentData) {
      child.parentData = _PopoverParentData();
    }
  }

  @override
  void dispose() {
    _glassLayer.layer = null;
    _cardLayer.layer = null;
    _clipLayer.layer = null;
    super.dispose();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    // Locating the anchor reads its ancestors' sizes, which layout may not:
    // the first layout places nothing, and the resolve phase after it finds
    // the anchor and lays the popover out again in the same frame.
    final anchor = _located;
    final padding =
        GlassMediaQueryDataInternal.onSubScreenIn(
          _padding,
          size: size,
          displayFeatures: _displayFeatures,
          anchorPoint: _center,
        ) +
        _margin;
    final room = Size(
      math.max(
        0,
        _maxWidth ?? size.width - 2 * PopoverMotion.margin - _margin.horizontal,
      ),
      math.max(0, size.height - padding.vertical),
    );
    if (_defaultContentSize case final fallback?) {
      // Offered twice the cap, content that takes all of it along a side
      // has no size of its own there.
      const offer = 2 * PopoverMotion.maxContentExtent;
      _card.layout(
        BoxConstraints.loose(const Size.square(offer)),
        parentUsesSize: true,
      );
      final own = _card.size;
      double fit(double own, double room, double fallback) =>
          own >= offer - precisionErrorTolerance
          ? math.min(fallback, room)
          : math.min(room, PopoverMotion.maxContentExtent);
      _card.layout(
        BoxConstraints.loose(
          Size(
            fit(own.width, room.width, fallback.width),
            fit(own.height, room.height, fallback.height),
          ),
        ),
        parentUsesSize: true,
      );
    } else {
      _card.layout(BoxConstraints.loose(room), parentUsesSize: true);
    }
    if (anchor == null) {
      _placement = null;
      _glass.layout(_PopoverConstraints(_shapeOf(_placementAt(Rect.zero))));
      return;
    }
    final placement = _placement = _placementAt(anchor, padding: padding);
    if (placement.content.size != _card.size) {
      _card.layout(BoxConstraints.tight(placement.content.size));
    }
    final shape = _shapeOf(placement);
    if (!_sameShape(shape, _shape)) {
      _shape = shape;
      _cardClip = shape.path.shift(
        placement.bounds.topLeft - placement.content.topLeft,
      );
    }
    _glass.layout(_PopoverConstraints(_shape!));
  }

  PopoverPlacement _placementAt(
    Rect anchor, {
    EdgeInsets padding = EdgeInsets.zero,
  }) => placePopover(
    size: _card.size,
    source: anchor,
    screen: size,
    padding: padding,
    textDirection: _textDirection,
    permittedArrowDirections: _permittedArrowDirections,
    canOverlapSource: _canOverlapAnchor,
  );

  static PopoverShape _shapeOf(PopoverPlacement placement) {
    final bounds = placement.bounds;
    final vertical =
        placement.arrowDirection == GlassPopoverArrowDirection.down ||
        placement.arrowDirection == GlassPopoverArrowDirection.up;
    return PopoverShape(
      content: placement.content.shift(-bounds.topLeft),
      arrowDirection: placement.arrowDirection,
      arrowCenter:
          placement.arrowCenter - (vertical ? bounds.left : bounds.top),
      cornerRadius: PopoverTuning.cornerRadius,
    );
  }

  // A popover that only moves keeps its shape, so its glass keeps the
  // outline it sampled: a shape worked out at another place differs from
  // it by rounding alone.
  static bool _sameShape(PopoverShape shape, PopoverShape? kept) {
    if (kept == null) return false;
    const within = 1e-6;
    bool near(double a, double b) => (a - b).abs() <= within;
    return shape.arrowDirection == kept.arrowDirection &&
        shape.cornerRadius == kept.cornerRadius &&
        near(shape.arrowCenter, kept.arrowCenter) &&
        near(shape.content.left, kept.content.left) &&
        near(shape.content.top, kept.content.top) &&
        near(shape.content.right, kept.content.right) &&
        near(shape.content.bottom, kept.content.bottom);
  }

  Matrix4 _around(Offset at) {
    final anchor = _placement!.anchor;
    final s = scale.value;
    final m = Matrix4.translationValues(anchor.dx, anchor.dy, 0);
    m.multiply(Matrix4.diagonal3Values(s, s, 1));
    m.multiply(
      Matrix4.translationValues(at.dx - anchor.dx, at.dy - anchor.dy, 0),
    );
    return m;
  }

  Matrix4 _transformOf(RenderBox child) => _around(
    identical(child, _glass)
        ? _placement!.bounds.topLeft
        : _placement!.content.topLeft,
  );

  // Where the anchor is now; where it was as the popover was asked for, if
  // it left before the popover first found it; null once it left later, so
  // the popover stays.
  Rect? get _whereabouts =>
      _anchor.locate() ?? (_located == null ? _anchor.openedAt : null);

  // The anchor can move without laying the popover out: a scroll under it,
  // a nested navigator's page sliding, a sheet dragged. Each round reads
  // where it stands, and a frame in which it stays runs no round for it.
  @override
  bool get resolvesEveryFrame {
    final at = _whereabouts;
    return at != null && at.shift(-localToGlobal(Offset.zero)) != _located;
  }

  // Placed for another position of the anchor, or of the popover's own box,
  // the popover lays out again in the same frame, before it paints.
  @override
  void resolve() {
    final at = _whereabouts;
    if (at == null) return;
    final local = at.shift(-localToGlobal(Offset.zero));
    if (local == _located) return;
    _located = local;
    _center = at.center;
    markNeedsLayout();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_shown) {
      _glassLayer.layer = null;
      _cardLayer.layer = null;
      _clipLayer.layer = null;
      return;
    }
    _glassLayer.layer = context.pushTransform(
      needsCompositing,
      offset,
      _transformOf(_glass),
      (context, offset) => context.paintChild(_glass, offset),
      oldLayer: _glassLayer.layer,
    );
    _cardLayer.layer = context.pushTransform(
      needsCompositing,
      offset,
      _transformOf(_card),
      (context, offset) {
        _clipLayer.layer = context.pushClipPath(
          needsCompositing,
          offset,
          Offset.zero & _card.size,
          _cardClip,
          (context, offset) => context.paintChild(_card, offset),
          oldLayer: _clipLayer.layer,
        );
      },
      oldLayer: _cardLayer.layer,
    );
  }

  // The popover takes taps across its frame, the arrow's strip included,
  // as UIKit's popover view does; the card takes its own first.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (!_shown) return false;
    final hit = result.addWithPaintTransform(
      transform: _transformOf(_card),
      position: position,
      hitTest: (result, position) => _card.hitTest(result, position: position),
    );
    if (hit) return true;
    final toGlass = Matrix4.tryInvert(_transformOf(_glass));
    if (toGlass == null) return false;
    return (Offset.zero & _glass.size).contains(
      MatrixUtils.transformPoint(toGlass, position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_placement == null) return;
    transform.multiply(_transformOf(child));
  }
}
