import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/widgets/controls/activity_indicator.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_semantics.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_content.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_highlight.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_parts.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_style.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A chain of render-object widgets that follows the frames of a menu's
/// motion: [template] makes the chain again from each frame, which updates
/// the render objects and builds nothing.
MotionDriven menuDriven<T>(
  ValueListenable<T> frames,
  SingleChildRenderObjectWidget Function(T frame) template, {
  Widget? child,
  Key? key,
}) => MotionDriven(
  key: key,
  template: () => template(frames.value),
  child: child,
);

/// Lays its child out at [rect]'s size and draws it at [rect]'s corner, taking
/// all the room it is given: a move repaints, a resize lays out.
///
/// [inner] continues the chain inside it.
@internal
SingleChildRenderObjectWidget menuPlacement(
  Rect rect, [
  SingleChildRenderObjectWidget? inner,
]) => OverflowBox(
  alignment: Alignment.topLeft,
  minWidth: rect.width,
  maxWidth: rect.width,
  minHeight: rect.height,
  maxHeight: rect.height,
  child: Transform.translate(offset: rect.topLeft, child: inner),
);

/// A clip to [rrect] in the clipped box's coordinates; touches outside it
/// pass through.
@internal
class const MenuClip(
  /// The clip.
  final RRect rrect,
) extends CustomClipper<RRect> {
  /// Creates a clip to [rrect].
  this;

  @override
  RRect getClip(Size size) => rrect;

  @override
  bool shouldReclip(MenuClip oldClipper) => oldClipper.rrect != rrect;
}

/// The elements of one card, each at its frame in the card's content.
///
/// The element widgets are made once per layout, style and content, so
/// building the rows again with the same three rebuilds none of them. A
/// row, a cell or a section header is [style]'s builder or its default
/// part, inside the row's semantics; whether the card's [highlight] shows on
/// a row reaches it as a listenable.
@internal
class const MenuRows({
  /// The card's layout.
  required final MenuLayout layout,

  /// The colors.
  required final GlassMenuStyle style,

  /// The target of the submenu row a card grows out of, or null.
  required final int? hidden,

  /// The card's highlight, which its rows hear.
  required final MenuCardHighlight highlight,

  /// The menu's entries and their state.
  required final MenuContent content,
  super.key,
}) extends StatefulWidget {
  /// Creates the rows of [layout]; the submenu row [hidden] names is drawn
  /// by its card instead.
  this;

  @override
  State<MenuRows> createState() => _MenuRowsState();
}

class _MenuRowsState() extends State<MenuRows> {
  List<Widget>? _children;

  @override
  void didUpdateWidget(MenuRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.layout, widget.layout) ||
        !identical(oldWidget.style, widget.style) ||
        !identical(oldWidget.content, widget.content) ||
        !identical(oldWidget.highlight, widget.highlight)) {
      _children = null;
    } else if (oldWidget.hidden != widget.hidden) {
      _rehide(oldWidget.hidden, widget.hidden);
    }
  }

  // Only the rows that hide or show again are made anew; the others keep
  // their widgets, so they do not build.
  void _rehide(int? from, int? to) {
    final children = _children;
    if (children == null) return;
    final elements = widget.layout.elements;
    var slot = 0;
    for (var i = 0; i < elements.length; i++) {
      final element = elements[i];
      if (element.kind == MenuPlacedKind.cardHeader) continue;
      if (element.target >= 0 &&
          (element.target == from || element.target == to)) {
        children[slot] = _element(i);
      }
      slot++;
    }
    _children = List.of(children);
  }

  Widget _element(int i) {
    final layout = widget.layout;
    final element = layout.elements[i];
    return _MenuElement(
      key: ValueKey<int>(i),
      element: element,
      style: widget.style,
      width: layout.width,
      content: widget.content,
      highlighted: widget.highlight.litOf(element.target),
      hidden:
          element.kind == MenuPlacedKind.row &&
          element.entry is GlassSubmenu &&
          widget.hidden == element.target,
    );
  }

  List<Widget> _build() => [
    for (var i = 0; i < widget.layout.elements.length; i++)
      if (widget.layout.elements[i].kind != MenuPlacedKind.cardHeader)
        _element(i),
  ];

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final all = _children ??= _build();
    return SizedBox(
      width: layout.width,
      height: layout.height,
      child: Stack(
        clipBehavior: .none,
        children: all,
      ),
    );
  }
}

class const _MenuElement({
  required final MenuPlaced element,
  required final GlassMenuStyle style,
  required final double width,
  required final MenuContent content,
  required final ValueListenable<bool> highlighted,
  final bool hidden = false,
  super.key,
}) extends StatelessWidget {
  // A row that is a target is described by its zone in the menu's layer;
  // one that is not (a disabled row, a header, a loading row) describes
  // itself, as the zone would.
  Widget _described(Widget child) => element.target >= 0
      ? ExcludeSemantics(child: child)
      : Semantics.fromProperties(
          properties: menuRowSemantics(element),
          excludeSemantics: true,
          child: child,
        );

  Widget _at(double center, double extent, Widget child) =>
      PositionedDirectional(
        start: center - extent / 2,
        width: extent,
        top: 0,
        bottom: 0,
        child: Center(child: child),
      );

  @override
  Widget build(BuildContext context) {
    final element = this.element;
    final rect = element.rect;
    return Positioned.fromRect(
      rect: rect,
      child: switch (element.kind) {
        MenuPlacedKind.row when hidden => Opacity(
          opacity: 0,
          child: _row(context),
        ),
        MenuPlacedKind.row ||
        MenuPlacedKind.palette ||
        MenuPlacedKind.small ||
        MenuPlacedKind.medium => _row(context),
        MenuPlacedKind.header => _header(context),
        MenuPlacedKind.separator => ColoredBox(
          color: style.separatorColor!,
        ),
        MenuPlacedKind.loading => _loading(context),
        MenuPlacedKind.widget => _widget(),
        MenuPlacedKind.cardHeader => const SizedBox.shrink(),
      },
    );
  }

  GlassMenuMetrics get _metrics => content.metrics;

  TextDirection get _direction =>
      content.rtl ? TextDirection.rtl : TextDirection.ltr;

  // A row or a cell of an item or a submenu.
  Widget _row(BuildContext context) {
    final GlassMenuEntry entry;
    final bool enabled;
    switch (element.entry) {
      case final GlassMenuItem item:
        entry = item;
        enabled = item.enabled;
      case final GlassSubmenu submenu:
        entry = submenu;
        enabled = submenu.enabled;
      default:
        return const SizedBox.shrink();
    }
    final details = GlassMenuRowDetails(
      entry: entry,
      element: element,
      enabled: enabled,
      highlighted: highlighted,
      metrics: _metrics,
      textDirection: _direction,
      style: style,
    );
    return _described(
      style.rowBuilder?.call(context, details) ??
          GlassMenuRow(details: details),
    );
  }

  Widget _header(BuildContext context) {
    final details = GlassMenuHeaderDetails(
      title: element.title ?? '',
      element: element,
      metrics: _metrics,
      textDirection: _direction,
      style: style,
    );
    return _described(
      style.headerBuilder?.call(context, details) ??
          GlassMenuSectionHeader(details: details),
    );
  }

  Widget _loading(BuildContext context) {
    final check = element.imageCenter ?? _metrics.imageCenter;
    return _described(
      Stack(
        children: [
          _at(
            check,
            MenuLook.imageSlot,
            GlassActivityIndicator(
              style: GlassActivityIndicatorStyle(color: style.disabledColor),
            ),
          ),
          PositionedDirectional(
            start: element.titleStart,
            end: width - element.titleEnd,
            top: 0,
            bottom: 0,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: menuText(
                context,
                element.title ?? '',
                MenuLook.titleRole,
                style.textStyle!,
                style.disabledColor!,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _widget() {
    final entry = element.entry;
    if (entry is! GlassMenuWidget) return const SizedBox.shrink();
    final key = element.key;
    final Widget child = Builder(builder: entry.builder);
    return OverflowBox(
      alignment: .topCenter,
      minHeight: 0,
      maxHeight: double.infinity,
      child: Padding(
        padding: .symmetric(horizontal: _metrics.widgetInset),
        child: entry.height != null || key == null
            ? child
            : MotionMeasure(
                onSize: (_, size) => content.reportHeight(key, size.height),
                child: child,
              ),
      ),
    );
  }
}
