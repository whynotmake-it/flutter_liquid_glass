part of 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold.dart';

enum _SideForm() {
  hidden,
  rail,
  sidebar,
}

// The rail's width and the sidebar's narrowest, between which the side's
// content changes from the rail's to the sidebar's.
@immutable
final class const _SideWidths({
  required final double rail,
  required final double minimum,
}) {
  // How far the side has opened from the rail to the sidebar's narrowest,
  // 0 to 1, at [width].
  double openAt(double width) => minimum <= rail
      ? (width > rail ? 1.0 : 0.0)
      : ((width - rail) / (minimum - rail)).clamp(0.0, 1.0);

  // How far a circle [extent] wide stands from the rail's sides.
  double railInset(double extent) => (rail - extent) / 2;

  // The width a row's title lies on while it fades, in [room].
  double narrowestRow(EdgeInsetsDirectional room) =>
      minimum - room.start - room.end;
}

typedef _SideToggle = ({VoidCallback onPressed, String semanticLabel});

double _lerp(double a, double b, double t) => a + (b - a) * t;

// Lays the side's content out at the side's [width], at the edge it stands
// at, or with [edge] the divider centered on the side's trailing edge.
class _SideLayout(
  final ValueListenable<double> width, {
  required final bool rtl,
  required final double margin,
  final bool edge = false,
}) extends SingleChildLayoutDelegate {
  this : super(relayout: width);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: edge ? GlassColumnDivider.width : math.max(0, width.value),
        height: constraints.maxHeight,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final start = margin + (edge ? width.value - childSize.width / 2 : 0.0);
    return Offset(rtl ? size.width - start - childSize.width : start, 0);
  }

  @override
  bool shouldRelayout(_SideLayout oldDelegate) =>
      oldDelegate.width != width ||
      oldDelegate.rtl != rtl ||
      oldDelegate.margin != margin ||
      oldDelegate.edge != edge;
}

// Where the chrome lays the glass out: the side's button, the room the side
// fills the height of less its margin, the edge the side stands at, the
// side's corner radius, whether the glass fades into a flush panel's fill,
// and the tint the glass takes on as it grows into the side.
typedef _Place = ({
  Rect button,
  Size size,
  bool rtl,
  double margin,
  double radius,
  bool opaque,
  Color? tint,
});

// The corner radius of a side [margin] from the window's edges: concentric
// with the window's where they are known, the button's elsewhere.
double _floatingRadius(BuildContext context, double margin) {
  final window = GlassEnvironment.of(context).windowCornerRadius;
  return window == null ? _Regular.circle / 2 : math.max(0, window - margin);
}

// A flush side: its opaque fill and a hairline on the content's side, over
// the glass's [frame] and as present as the side has [grown], or over the
// whole box without them. It only paints: the scaffold's spans the whole
// chrome, and the sidebar's rows over it take their own touches.
class _FlushPanel({
  required final Color fill,
  required final Color line,
  required final double hairline,
  required final bool rtl,
  final ValueListenable<GlassFrame>? frame,
  final ValueListenable<double>? grown,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([frame, grown]));

  // The panel of [look] in [context], filled with [fill] unless [look]
  // names a fill.
  factory _FlushPanel.of(
    BuildContext context,
    GlassTabSidebarStyle look, {
    required Color fill,
    ValueListenable<GlassFrame>? frame,
    ValueListenable<double>? grown,
  }) => _FlushPanel(
    fill: GlassDynamicColor.resolve(look.backgroundColor ?? fill, context),
    line: GlassDynamicColor.resolve(
      look.separatorColor ?? GlassColors.separator,
      context,
    ),
    hairline: 1 / GlassTraits.of(context).viewPixelRatio,
    rtl: context.isRightToLeft,
    frame: frame,
    grown: grown,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = frame == null ? Offset.zero & size : frame!.value.rect;
    final present = grown?.value ?? 1;
    if (rect == null || present <= 0) return;
    Paint paint(Color color) =>
        Paint()..color = color.withValues(alpha: color.a * present);
    canvas
      ..drawRect(rect, paint(fill))
      ..drawRect(
        Rect.fromLTWH(
          rtl ? rect.left : rect.right - hairline,
          rect.top,
          hairline,
          rect.height,
        ),
        paint(line),
      );
  }

  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_FlushPanel oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.grown != grown ||
      oldDelegate.fill != fill ||
      oldDelegate.line != line ||
      oldDelegate.hairline != hairline ||
      oldDelegate.rtl != rtl;
}

// Clips the chrome's content to the glass it lies on while the glass
// morphs.
class _FrameClip(final ValueListenable<GlassFrame> frame)
    extends CustomClipper<Rect> {
  this : super(reclip: frame);

  @override
  Rect getClip(Size size) => frame.value.rect ?? Offset.zero & size;

  @override
  bool shouldReclip(_FrameClip oldClipper) => oldClipper.frame != frame;
}

// The side of the chrome the glass is leaving: it takes no touches and
// reads to no screen reader while it fades.
Widget _leaving(bool leaving, Widget child) => IgnorePointer(
  ignoring: leaving,
  child: ExcludeSemantics(excluding: leaving, child: child),
);

Widget _circle({
  required VoidCallback? onPressed,
  required String semanticLabel,
  required Widget child,
  Color? color,
}) => SizedBox.square(
  dimension: _Regular.circle,
  child: GlassButton(
    onPressed: onPressed,
    semanticLabel: semanticLabel,
    style: GlassButton.styleFrom(
      minimumSize: const Size.square(_Regular.circle),
      padding: EdgeInsets.zero,
      iconColor: color,
      iconSize: _Regular.glyphSize,
    ),
    child: child,
  ),
);

// The button that shows the sidebar, alone on the glass circle the hidden
// side morphs from.
class const _SidebarButton({
  required final VoidCallback onPressed,
  required final GlassTabBarStyle look,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: onPressed,
    semanticLabel: GlassLocalizations.of(context).showSidebarLabel,
    builder: (context, details) => Center(child: details.label),
    child: IconTheme.merge(
      data: IconThemeData(
        color: StateColors(context, const {})(look.foregroundColor),
        size: _Regular.glyphSize,
      ),
      child: const GlassSidebarGlyph(),
    ),
  );
}

// The bottom accessory over the content on a regular width: its own glass
// capsule, as wide as its content and 20 a side.
class const _RegularAccessory({required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.bar,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _Regular.accessoryPadding,
      ),
      child: Center(widthFactor: 1, child: child),
    ),
  );
}

// The leading inset the chrome gives the tab shown: the side's width while
// it stands beside the content, moving with a hand on its edge or a fold.
class const _SideInset({
  required final ValueListenable<double> inset,
  required super.child,
}) extends InheritedWidget {
  static ValueListenable<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SideInset>()?.inset;

  @override
  bool updateShouldNotify(_SideInset oldWidget) => inset != oldWidget.inset;
}

// A tab beside the side: its safe area takes the [settled] inset, and the
// tab shown is laid out as far toward the trailing side again as the
// side's live edge has gone past it, so its content follows the edge
// without a rebuild while a hand or a fold moves it.
class const _TabInset({
  required final double settled,
  required final bool live,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomSingleChildLayout(
    delegate: _InsetShift(
      live ? _SideInset.maybeOf(context) : null,
      settled: settled,
      rtl: context.isRightToLeft,
    ),
    child: child,
  );
}

// Lays a child out as far toward the trailing side as [live] stands past
// [settled], and that much narrower.
class _InsetShift(
  final ValueListenable<double>? live, {
  required final double settled,
  required final bool rtl,
}) extends SingleChildLayoutDelegate {
  this : super(relayout: live);

  double get _shift => (live?.value ?? settled) - settled;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: math.max(0, constraints.maxWidth - _shift),
        height: constraints.maxHeight,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      Offset(rtl ? 0 : _shift, 0);

  @override
  bool shouldRelayout(_InsetShift oldDelegate) =>
      oldDelegate.live != live ||
      oldDelegate.settled != settled ||
      oldDelegate.rtl != rtl;
}

// A plain tab beside the sidebar: its leading safe area and its bars start
// past the sidebar, as UIKit's content beside a tab sidebar gets the
// sidebar's width as its leading safe area.
class const _Beside({required final double inset, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPane(
    covered: EdgeInsetsDirectional.only(start: inset),
    child: child,
  );
}
