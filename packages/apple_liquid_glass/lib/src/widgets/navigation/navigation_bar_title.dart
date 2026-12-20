part of 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar.dart';

/// line of the capsules' centers, when it fits in the [room] between the
/// page's capsules; else from the room's leading end, truncated at the
/// other.
class _TitleLayout(
  final ValueListenable<GlassTitleRoom?> room,
  final TextDirection direction, {

  /// Where the bar's items stand in the row.
  required final BarSides sides,

  /// How far the bar's items stand in from the sides of its box, before
  /// what covers them ([BarRoom.navigationInsetOf]).
  required final double inset,

  /// How far below the row's top the capsules are centered, and with them
  /// a centered title: they sit at the top of the row, the title's center
  /// on theirs on an iPhone and an iPad (device recordings, iOS 27.2
  /// simulator). On iPhone Duo the title's line is not measured (NEAR).
  required final double capsuleCenter,

  /// How much of the row's sides a sidebar or a hinge's band covers: the
  /// title centers on the rest, where the window buttons and the safe area
  /// leave it on the window's center.
  required final BarSides covered,

  /// Whether the title stands at the leading side, its top
  /// [_Metrics.inBarTitleTop] below the row's, as a large title in the bar
  /// does, rather than centered.
  final bool leading = false,
}) extends SingleChildLayoutDelegate {
  this : super(relayout: room);

  ({double left, double right}) _boxIn(Size size) =>
      (left: covered.left, right: size.width - covered.right);

  GlassTitleRoom _roomIn(Size size) {
    final bandLeft = sides.left - inset;
    final room = this.room.value;
    if (room == null) {
      return (start: sides.left, end: size.width - sides.right);
    }
    return (start: bandLeft + room.start, end: bandLeft + room.end);
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = _roomIn(constraints.biggest);
    return BoxConstraints(
      maxWidth: math.max(0, room.end - room.start),
      maxHeight: constraints.maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final room = _roomIn(size);
    if (leading) {
      return Offset(
        direction == TextDirection.rtl
            ? room.end - childSize.width
            : room.start,
        _Metrics.inBarTitleTop,
      );
    }
    final box = _boxIn(size);
    final center = (box.left + box.right) / 2;
    final half = childSize.width / 2;
    final fits =
        center - half >= room.start - 0.01 && center + half <= room.end + 0.01;
    final left = fits
        ? center - half
        : direction == TextDirection.rtl
        ? room.end - childSize.width
        : room.start;
    return Offset(left, capsuleCenter - childSize.height / 2);
  }

  @override
  bool shouldRelayout(_TitleLayout oldDelegate) =>
      leading != oldDelegate.leading ||
      !identical(room, oldDelegate.room) ||
      direction != oldDelegate.direction ||
      sides != oldDelegate.sides ||
      inset != oldDelegate.inset ||
      capsuleCenter != oldDelegate.capsuleCenter ||
      covered != oldDelegate.covered;
}

/// An inline title in the room the bar gives it, drawn, hit and read
/// only while it shows there ([glassBarTitleShows]): truncated down to 75
/// points and then gone for a wider title, down to nothing for a narrower
/// one. It is read as a heading of its own, so a screen reader reads the
/// bar's buttons before the page.
/// Like a label in UIKit, a title takes a hit only where something in it
/// takes input (a listener, a mouse region, an editable), so a window is
/// dragged by a title of text as by the rest of the bar.
class const _CrampedTitleDrops({
  // The page's end of its bar, which asks the title for its width.
  required final GlassPageBarLink link,
  // Whether the title opens a menu, and so takes every hit on it while it
  // shows more than half: not under a large title at rest.
  required final bool opensMenu,
  required final ValueListenable<double> shown,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderCrampedTitleDrops createRenderObject(BuildContext context) =>
      _RenderCrampedTitleDrops()
        ..link = link
        ..opensMenu = opensMenu
        ..shown = shown;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCrampedTitleDrops renderObject,
  ) {
    renderObject
      ..link = link
      ..opensMenu = opensMenu
      ..shown = shown;
  }
}

class _RenderCrampedTitleDrops() extends RenderProxyBox {
  bool _dropped = false;
  bool opensMenu = false;
  ValueListenable<double>? shown;

  GlassPageBarLink? _link;
  GlassPageBarLink? get link => _link;
  set link(GlassPageBarLink? value) {
    if (identical(value, _link)) return;
    if (attached) _release();
    _link = value;
    if (attached) value?.titleBox = this;
  }

  void _release() {
    if (identical(_link?.titleBox, this)) _link?.titleBox = null;
  }

  @override
  void markNeedsLayout() {
    super.markNeedsLayout();
    if (identical(_link?.titleBox, this)) _link?.titleChanged();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _link?.titleBox = this;
  }

  @override
  void detach() {
    _release();
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    final child = this.child;
    final room = constraints.maxWidth;
    // A title narrower than its room fits; one that fills a room of the
    // minimum width or more shows truncated whatever its own width.
    final dropped =
        child != null &&
        child.size.width >= room - 0.01 &&
        room < glassBarTitleMinWidth &&
        (room <= 0 ||
            !glassBarTitleShows(
              child.getMaxIntrinsicWidth(constraints.maxHeight),
              room,
            ));
    if (dropped == _dropped) return;
    _dropped = dropped;
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_dropped) super.paint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (_dropped) return false;
    if (opensMenu) {
      if ((shown?.value ?? 1) <= 0.5) return false;
      return super.hitTestChildren(result, position: position);
    }
    final probe = BoxHitTestResult();
    if (!super.hitTestChildren(probe, position: position)) return false;
    if (!probe.path.any((entry) => _takesInput(entry.target))) return false;
    return super.hitTestChildren(result, position: position);
  }

  static bool _takesInput(Object target) => switch (target) {
    TextSpan(:final recognizer, :final onEnter, :final onExit) =>
      recognizer != null || onEnter != null || onExit != null,
    RenderPointerListener() ||
    MouseTrackerAnnotation() ||
    RenderEditable() => true,
    _ => false,
  };

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (_dropped) return;
    config
      ..isSemanticBoundary = true
      ..isHeader = true;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (!_dropped) super.visitChildrenForSemantics(visitor);
  }
}

/// A large title that scrolls away with the content: it paints its child
/// moved by the content's offset and cut off at its own top, following the
/// scroll view without building or laying out.
class const _ScrollAway({
  required final ValueListenable<double> shift,
  required final ValueListenable<double> opacity,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ClipRect(
      clipper: const BelowTop(),
      child: MotionTransition(
        translateY: shift,
        opacity: opacity,
        child: child,
      ),
    ),
  );
}

/// The circle a title menu shows after the title: 20 points, a 17.67 point
/// disc of secondarySystemFill with a chevron down 8.67 by 5 in the
/// secondary label color, its middle half a point below the disc's
/// (screenshot of the iOS 27.2 simulator at 3x).
class const _TitleMenuGlyph() extends StatelessWidget {
  static const double gap = 6;
  static const double size = 20;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size.square(size),
      painter: _TitleMenuPainter(
        disc: GlassDynamicColor.resolve(
          GlassColors.secondarySystemFill,
          context,
        ),
        chevron: GlassTheme.colorsOf(context).secondaryLabel,
      ),
    ),
  );
}

/// A title with a menu in a room narrower than its circle and the gap
/// before it: laid out that wide, its text truncated away, and cut where
/// the room ends (what iOS shows there is not measured).
class const _CutTitleMenu({required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderCutTitleMenu createRenderObject(BuildContext context) =>
      _RenderCutTitleMenu();
}

class _RenderCutTitleMenu() extends RenderProxyBox {
  final _clip = LayerHandle<ClipRectLayer>();

  static BoxConstraints _widened(BoxConstraints constraints) =>
      constraints.copyWith(
        maxWidth: math.max(
          constraints.maxWidth,
          _TitleMenuGlyph.gap + _TitleMenuGlyph.size,
        ),
      );

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    child?.getDryLayout(_widened(constraints)) ?? Size.zero,
  );

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_widened(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null || child.size.width <= size.width) {
      _clip.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}

class _TitleMenuPainter({
  required final Color disc,
  required final Color chevron,
}) extends CustomPainter {
  static const double _stroke = 1.4;

  @override
  void paint(Canvas canvas, Size size) {
    const half = _stroke / 2;
    canvas
      ..drawCircle(const Offset(10, 10), 17.67 / 2, Paint()..color = disc)
      ..drawPath(
        Path()
          ..moveTo(5.67 + half, 8 + half)
          ..lineTo(10, 13 - half)
          ..lineTo(5.67 + 8.67 - half, 8 + half),
        Paint()
          ..color = chevron
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_TitleMenuPainter oldDelegate) =>
      oldDelegate.disc != disc || oldDelegate.chevron != chevron;
}
