import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A section of slivers whose [header] pins at the bar while the section
/// scrolls under it, and grows the bar's edge effect by the header's height.
///
/// UIKit: a section of a plain `UITableView`, whose header pins. Flutter: a
/// [SliverMainAxisGroup] whose first sliver is a `PinnedHeaderSliver`.
///
/// Lay it out in the `CustomScrollView` of a `GlassContentScroll`: once the
/// header's place passes the bar's far edge, which rises as a large title
/// collapses, the header stands there over [slivers] scrolling under it, and
/// the top scroll edge effect of the `GlassContentScroll` reaches past the bar
/// by the header's height in the same frame, to cover them. The section's end
/// pushes the header up, and it fades over its height as it goes; the edge
/// effect lets it go once the section's end has passed the bar. Outside a
/// `GlassContentScroll` the header pins at the scroll view's top and grows no
/// edge effect.
///
/// The header of a plain `GlassSliverListSection` pins the same way.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the plain table's header
/// (lists passport, "Recheck: grouped and plain tables").
///
/// See also:
///
///  * `GlassContentScroll`, whose top edge effect the pinned header grows.
///  * [SliverMainAxisGroup], Flutter's group of slivers, which it lays
///    [slivers] out as.
class const GlassPinnedSection({
  /// The header that pins at the bar, usually a [Text] on the page's
  /// background.
  required final Widget header,

  /// The slivers of the section, laid out after [header].
  required final List<Widget> slivers,
  super.key,
}) extends StatelessWidget {
  /// Lays out [slivers] after [header], which pins at the bar.
  this;

  @override
  Widget build(BuildContext context) {
    final scope = PinnedHeaderScope.maybeOf(context);
    return PinnedSectionLayout(
      headers: scope?.headers,
      gap: 0,
      slivers: [
        PinnedSectionHeader(scope: scope, child: header),
        ...slivers,
      ],
    );
  }
}

/// Where the section headers a scroll view pins stand, and what they tell
/// the top edge effect: a `GlassContentScroll` gives it to its scroll view.
///
/// UIKit pins a plain list's section header at the bar's far edge, which
/// rises as a large title collapses, and grows the bar's band by the
/// header's height while a header is pinned (list passport).
@internal
class const PinnedHeaderScope({
  /// The distance from the scroll view's top to the bar's far edge with
  /// the content at rest.
  required final double top,

  /// How far the bar's far edge rises as the content scrolls: its large
  /// title and stacked search field going away.
  required final double collapse,

  /// Where pinned headers tell the band how far past the bar they reach.
  required final PinnedHeaders headers,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Pins headers [top] points down the scroll view, rising by up to
  /// [collapse] as the content scrolls, and tells [headers] of them.
  this;

  /// The scope above [context], or null outside a content scroll.
  static PinnedHeaderScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PinnedHeaderScope>();

  @override
  bool updateShouldNotify(PinnedHeaderScope oldWidget) =>
      top != oldWidget.top ||
      collapse != oldWidget.collapse ||
      !identical(headers, oldWidget.headers);
}

/// How far past the bar the pinned headers reach: the tallest pinned
/// header's height, 0 with none pinned.
@internal
final class PinnedHeaders() extends ValueNotifier<double> {
  /// Creates the registry with no header pinned.
  this : super(0);

  final Map<Object, double> _heights = {};

  /// [header] is pinned [height] points tall, or no longer pinned at 0.
  void report(Object header, double height) {
    if (height > 0) {
      _heights[header] = height;
    } else {
      _heights.remove(header);
    }
    value = _heights.values.fold(0, math.max);
  }
}

/// The header of a plain list section or a [GlassPinnedSection], which pins
/// at the bar's far edge while its section scrolls under it, as UIKit's plain
/// table pins it.
///
/// It pins once it would pass the line, and its [PinnedSectionLayout] pushes it
/// out with its last row and fades it.
///
/// Measured on the iOS 27.2 simulator (lists passport, "Recheck: grouped and
/// plain tables").
@internal
class const PinnedSectionHeader({
  /// The line the header pins at, or null for the scroll view's top.
  required final PinnedHeaderScope? scope,
  required super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Pins [child] where [scope] says.
  this;

  @override
  RenderSliverSingleBoxAdapter createRenderObject(BuildContext context) =>
      _RenderPinnedHeader(
        top: scope?.top ?? 0,
        collapse: scope?.collapse ?? 0,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSliverSingleBoxAdapter renderObject,
  ) => (renderObject as _RenderPinnedHeader)
    ..top = scope?.top ?? 0
    ..collapse = scope?.collapse ?? 0;
}

class _RenderPinnedHeader({
  required var double _top,
  required var double _collapse,
}) extends RenderSliverSingleBoxAdapter {
  final _fade = LayerHandle<OpacityLayer>();

  /// The line's distance from the viewport's top with the content at rest.
  double get top => _top;
  set top(double value) {
    if (value == _top) return;
    _top = value;
    markNeedsLayout();
  }

  /// How far the line rises as the content scrolls.
  double get collapse => _collapse;
  set collapse(double value) {
    if (value == _collapse) return;
    _collapse = value;
    markNeedsLayout();
  }

  /// Where the header pins at the last layout, from the viewport's top.
  double line = 0;

  /// Where the header's place in the list stands at the last layout, from
  /// the viewport's top.
  double natural = 0;

  /// Whether the header stood pinned at the last layout: its place had
  /// passed the line.
  bool get pinned => natural < line;

  /// How opaque the header draws, as its section pushes it past the line.
  double get opacity => _opacity;
  double _opacity = 1;
  set opacity(double value) {
    if (value == _opacity) return;
    _opacity = value;
    markNeedsPaint();
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      geometry = SliverGeometry.zero;
      return;
    }
    child.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final height = child.size.height;
    final viewport = RenderAbstractViewport.maybeOf(this);
    final scrolled = viewport is RenderViewportBase
        ? viewport.offset.pixels
        : 0.0;
    line = _top - scrolled.clamp(0.0, _collapse);
    final start =
        constraints.viewportMainAxisExtent - constraints.remainingPaintExtent;
    natural = start - constraints.scrollOffset;
    final origin = math.max(natural, line) - start;
    final paintExtent = clampDouble(
      height,
      0,
      math.max(0, constraints.remainingPaintExtent - origin),
    );
    final layoutExtent = clampDouble(
      height - constraints.scrollOffset,
      0,
      math.min(constraints.remainingPaintExtent, paintExtent),
    );
    geometry = SliverGeometry(
      scrollExtent: height,
      paintOrigin: origin,
      paintExtent: paintExtent,
      layoutExtent: layoutExtent,
      maxPaintExtent: height,
      maxScrollObstructionExtent: height,
      hasVisualOverflow: paintExtent < height,
    );
    (child.parentData! as SliverPhysicalParentData).paintOffset = Offset.zero;
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null || !geometry!.visible || _opacity <= 0) {
      _fade.layer = null;
      return;
    }
    if (_opacity >= 1) {
      _fade.layer = null;
      context.paintChild(child, offset);
      return;
    }
    _fade.layer = context.pushOpacity(
      offset,
      Color.getAlphaFromOpacity(_opacity),
      (context, offset) => context.paintChild(child, offset),
      oldLayer: _fade.layer,
    );
  }

  @override
  void dispose() {
    _fade.layer = null;
    super.dispose();
  }
}

/// A plain list section or a [GlassPinnedSection], whose header pins: after
/// laying its slivers out as a `SliverMainAxisGroup` does, which pushes the
/// pinned header up with the section's end, it fades the header by how far it
/// is pushed past the line, over its height, and tells [headers] the header's
/// height while it is pinned and its section has not passed the line by [gap],
/// the space before the next section's header, as UIKit's band keeps the
/// header's height until the next header reaches the line.
///
/// Measured on the iOS 27.2 simulator (lists passport, "Recheck: grouped and
/// plain tables").
@internal
class const PinnedSectionLayout({
  /// What hears the height of the pinned header, or null.
  required final PinnedHeaders? headers,

  /// The space before the next section's header.
  required final double gap,
  required super.slivers,
  super.key,
}) extends SliverMainAxisGroup {
  /// Lays out `slivers` as a section whose header pins.
  this;

  @override
  RenderSliverMainAxisGroup createRenderObject(BuildContext context) =>
      _RenderPinnedSection(headers: headers, gap: gap);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSliverMainAxisGroup renderObject,
  ) => (renderObject as _RenderPinnedSection)
    ..headers = headers
    ..gap = gap;
}

class _RenderPinnedSection({
  required var PinnedHeaders? _headers,
  required var double _gap,
}) extends RenderSliverMainAxisGroup {
  double get gap => _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  PinnedHeaders? get headers => _headers;
  set headers(PinnedHeaders? value) {
    if (identical(value, _headers)) return;
    _headers?.report(this, 0);
    _headers = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    super.performLayout();
    _RenderPinnedHeader? header;
    visitChildren(
      (child) => header ??= child is _RenderPinnedHeader ? child : null,
    );
    final pinned = header;
    if (pinned == null) return;
    final start =
        constraints.viewportMainAxisExtent - constraints.remainingPaintExtent;
    final top =
        start + (pinned.parentData! as SliverPhysicalParentData).paintOffset.dy;
    final height = pinned.geometry!.scrollExtent;
    final pushed = pinned.pinned ? math.max(0, pinned.line - top) : 0.0;
    pinned.opacity = height <= 0 ? 1 : clampDouble(1 - pushed / height, 0, 1);
    final end = start + geometry!.scrollExtent - constraints.scrollOffset;
    _headers?.report(
      this,
      pinned.pinned && end + gap > pinned.line ? height : 0,
    );
  }

  @override
  void detach() {
    _headers?.report(this, 0);
    super.detach();
  }
}
