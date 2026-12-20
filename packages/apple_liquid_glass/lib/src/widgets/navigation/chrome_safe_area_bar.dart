import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_content_scroll.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/keyboard_seat.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A bar of the app's own at the top or bottom edge of a page's content,
/// under the navigation bar or above the toolbar: the content keeps clear
/// of it and the scroll edge effect lies under it, as under the page's own
/// bars.
///
/// UIKit: a view registered with `UIScrollEdgeElementContainerInteraction`
/// and inset into the safe area. SwiftUI: `safeAreaBar(edge:content:)`.
/// Flutter: an `AppBar.bottom`, outside the bar.
///
/// Wrap the page's [GlassContentScroll] in it, inside a
/// [GlassPageScaffold]:
///
/// ```dart
/// GlassPageScaffold(
///   navigationBar: const GlassNavigationBar(title: Text('Mail')),
///   child: GlassSafeAreaBar(
///     edge: AxisDirection.up,
///     bar: const MailboxFilters(),
///     child: GlassContentScroll(
///       child: ListView(children: const [Text('Inbox')]),
///     ),
///   ),
/// )
/// ```
///
/// The bar is as tall as it lays out, so a bar of text grows with Dynamic
/// Type, and in the frame its height changes the content's media query
/// padding at its edge grows by it, the scroll edge effect reaches its far
/// edge and a plain list's section headers pin under it. A bar at the top
/// rides the navigation bar's far edge up as a large title folds away.
/// Bars stack: each wraps the next, the outer one nearer the edge. The bar
/// gets no media query padding at the top or bottom; it reads before the
/// content at the top and after it at the bottom.
///
/// Fidelity. The automatic edge effect stays hard under a navigation bar
/// with a bar below it and reaches the bar's far edge; elsewhere the bar
/// takes a custom bar's soft effect, even over a floating toolbar or tab
/// bar, which has none of its own. iOS 27's effect over a navigation bar
/// and a bar below it is not measured.
///
/// See also:
///
///  * [GlassPageScaffold], the page it stands in.
///  * `GlassKeyboardBar`, a bar that rides on the keyboard.
///  * [GlassContentScroll], the content under it.
class const GlassSafeAreaBar({
  /// The edge: [AxisDirection.up] under the navigation bar,
  /// [AxisDirection.down] above the toolbar or tab bar.
  required final AxisDirection edge,

  /// The bar, as wide as the content and as tall as it lays out.
  required final Widget bar,

  /// The content, usually a [GlassContentScroll].
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Puts [bar] at [edge] of [child].
  this
    : assert(
        edge == AxisDirection.up || edge == AxisDirection.down,
        'A bar stands at the top or the bottom.',
      );

  @override
  State<GlassSafeAreaBar> createState() => _GlassSafeAreaBarState();
}

class _GlassSafeAreaBarState() extends State<GlassSafeAreaBar> {
  late final MotionClock _clock = MotionClockScope.of(context);
  late final _rise = MotionSignal<double>(0, clock: _clock);
  ValueNotifier<MotionScroll?>? _active;
  MotionScroll? _scroll;
  MotionSelection<double>? _scrolledBy;
  double _collapse = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chrome = GlassChrome.maybeOf(context);
    _collapse = chrome?.edges.scrolledUnderAfter ?? 0;
    final active = chrome?.active;
    if (!identical(active, _active)) {
      _active?.removeListener(_follow);
      _active = active?..addListener(_follow);
    }
    _follow();
  }

  @override
  void didUpdateWidget(GlassSafeAreaBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.edge != oldWidget.edge) _follow();
  }

  @override
  void dispose() {
    _active?.removeListener(_follow);
    _scrolledBy?.removeRenderListener(_moved);
    super.dispose();
  }

  // The claimed scroll view changes during a build, so the bar follows it
  // without building, as the navigation bar does.
  void _follow() {
    final next = widget.edge == AxisDirection.up ? _active?.value : null;
    if (!identical(next, _scroll)) {
      _scrolledBy?.removeRenderListener(_moved);
      _scroll = next;
      _scrolledBy = next?.select((scroll) {
        final metrics = scroll.metrics;
        if (metrics == null || !metrics.hasContentDimensions) return 0.0;
        return metrics.pixels - metrics.minScrollExtent;
      })?..addRenderListener(_moved);
    }
    _moved();
  }

  void _moved() {
    final scrolled = _scrolledBy?.value ?? 0;
    _rise.write(_clock.now, -scrolled.clamp(0.0, _collapse));
  }

  @override
  Widget build(BuildContext context) {
    final top = widget.edge == AxisDirection.up;
    final padding = MediaQuery.paddingOf(context);
    return CustomMultiChildLayout(
      delegate: _SafeAreaBarLayout(
        top: top,
        line: top ? padding.top : padding.bottom,
      ),
      children: [
        LayoutId(
          id: _SafeAreaBarSlot.content,
          child: Semantics(
            container: true,
            sortKey: const OrdinalSortKey(1),
            child: LayoutBuilder(
              builder: (context, constraints) => clearOfBar(
                context,
                edge: widget.edge,
                height:
                    (constraints as BarRoomConstraints).room -
                    (top ? padding.top : padding.bottom),
                child: widget.child,
              ),
            ),
          ),
        ),
        LayoutId(
          id: _SafeAreaBarSlot.bar,
          child: Semantics(
            container: true,
            sortKey: OrdinalSortKey(top ? 0 : 2),
            child: MotionTransition(
              translateY: _rise,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: true,
                child: widget.bar,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// [child] keeping clear of a bar [height] tall at [edge] of a page's
/// content, past the page's bars: its media query padding at that edge
/// grows by it, from [media] (the media query at [context] when null), and
/// so do the page's chrome edges, which pinned headers and the scroll
/// view's edge effect read.
@internal
Widget clearOfBar(
  BuildContext context, {
  required AxisDirection edge,
  required double height,
  required Widget child,
  MediaQueryData? media,
}) {
  final top = edge == AxisDirection.up;
  final data = media ?? MediaQuery.of(context);
  final content = MediaQuery(
    data: data.copyWith(
      padding: top
          ? data.padding.copyWith(top: data.padding.top + height)
          : data.padding.copyWith(bottom: data.padding.bottom + height),
    ),
    child: child,
  );
  final chrome = GlassChrome.maybeOf(context);
  if (chrome == null) return content;
  return chrome.withEdges(chrome.edges.adding(edge, height), child: content);
}

enum _SafeAreaBarSlot() {
  content,
  bar,
}

class _SafeAreaBarLayout({
  required final bool top,
  // The distance of the bar's edge from the page's edge: the padding at
  // that edge, the far edge of the page's bar.
  required final double line,
}) extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final bar = layoutChild(
      _SafeAreaBarSlot.bar,
      BoxConstraints.tightFor(width: size.width).enforce(
        BoxConstraints(maxHeight: size.height),
      ),
    );
    layoutChild(
      _SafeAreaBarSlot.content,
      BarRoomConstraints.tight(size, room: line + bar.height),
    );
    positionChild(_SafeAreaBarSlot.content, Offset.zero);
    positionChild(
      _SafeAreaBarSlot.bar,
      Offset(0, top ? line : size.height - line - bar.height),
    );
  }

  @override
  bool shouldRelayout(_SafeAreaBarLayout oldDelegate) =>
      top != oldDelegate.top || line != oldDelegate.line;
}
