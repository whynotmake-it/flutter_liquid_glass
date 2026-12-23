import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/widgets/controls/page_control.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_scroll_physics.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// When a [GlassPageView] shows its page control.
///
/// SwiftUI: `PageTabViewStyle.IndexDisplayMode`.
enum GlassPageIndexDisplay() {
  /// Only with more than one page.
  automatic,

  /// Always, one page or none included.
  always,

  /// Never.
  never,
}

/// Pages that turn under a finger, with a page control over their bottom
/// edge that follows them and turns them.
///
/// UIKit: a `UIPageViewController` with a `UIPageControl`. SwiftUI: a
/// `TabView` with `.tabViewStyle(.page)`. Flutter: a `PageView`.
///
/// The pages turn on [GlassPageScrollPhysics]. A [GlassPageControl] stands
/// centered across the bottom edge, 25.67 points tall, as SwiftUI's page style
/// lays it out; its current page changes as a turning page passes halfway, and
/// a tap or a scrub on it turns the pages there. [indexDisplay] says when it
/// shows, and [backgroundStyle] when its platter does: SwiftUI's `.always`
/// background display mode is [GlassPageControlBackground.prominent].
///
/// A drag starts moving the pages once the finger has gone 10 points, as a
/// UIKit scroll view's does, where Flutter waits 18; the pages' own
/// recognizers take the same slop.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the control's place at the
/// foot of a full-screen `TabView` (page control API passport, "SwiftUI page
/// styles"). Not measured: the turn a tap on the control starts, which runs as
/// one from code does, 0.32 s easing in and out
/// ([GlassPageScrollPhysics.turnFromCodeDuration]).
///
/// See also:
///
///  * [GlassPageScrollPhysics], the physics its pages turn on.
///  * [GlassPageControl], the control over its pages.
///  * [PageView], Flutter's pages without a control.
class GlassPageView extends StatefulWidget {
  /// Creates pages of [children].
  const GlassPageView({
    required List<Widget> this.children,
    this.controller,
    this.onPageChanged,
    this.scrollDirection = Axis.horizontal,
    this.pageSpacing = 0,
    this.indexDisplay = GlassPageIndexDisplay.automatic,
    this.backgroundStyle = GlassPageControlBackground.automatic,
    this.semanticLabel,
    super.key,
  }) : assert(pageSpacing >= 0, 'a spacing of zero or more'),
       _itemCount = null,
       _itemBuilder = null;

  /// Creates [itemCount] pages that `itemBuilder` builds as each comes near
  /// the screen, as [PageView.builder] does.
  const GlassPageView.builder({
    required int this._itemCount,
    required IndexedWidgetBuilder this._itemBuilder,
    this.controller,
    this.onPageChanged,
    this.scrollDirection = Axis.horizontal,
    this.pageSpacing = 0,
    this.indexDisplay = GlassPageIndexDisplay.automatic,
    this.backgroundStyle = GlassPageControlBackground.automatic,
    this.semanticLabel,
    super.key,
  }) : assert(pageSpacing >= 0, 'a spacing of zero or more'),
       children = null;

  /// The pages, or null for pages [GlassPageView.builder] builds.
  final List<Widget>? children;

  final int? _itemCount;
  final IndexedWidgetBuilder? _itemBuilder;

  /// Which page shows and turns them from code, or null for the view's
  /// own.
  final PageController? controller;

  /// Called with the page that shows as a turning page passes halfway.
  final ValueChanged<int>? onPageChanged;

  /// The axis the pages turn along.
  ///
  /// Vertical pages show no page control, as UIKit's vertical page view
  /// controller draws none.
  final Axis scrollDirection;

  /// The space between two pages as they turn, each page as large as the
  /// view (UIKit `interPageSpacing`): 20 turns a 402 point page on a pitch
  /// of 422.
  final double pageSpacing;

  /// When the page control shows.
  final GlassPageIndexDisplay indexDisplay;

  /// When the page control's platter shows.
  final GlassPageControlBackground backgroundStyle;

  /// What screen readers read for the page control.
  final String? semanticLabel;

  /// How many pages there are: the page control's count.
  int get itemCount => children?.length ?? _itemCount!;

  /// The points a finger travels before a drag moves the pages.
  ///
  /// Measured on the iOS 27.2 simulator (page view passport, "Paging motion").
  static const _touchSlop = 10.0;

  @override
  State<GlassPageView> createState() => _GlassPageViewState();
}

class _GlassPageViewState() extends State<GlassPageView> {
  final _hold = _ArenaHold();
  PageController? _own;
  late int _page = _controller.initialPage;

  PageController get _controller =>
      widget.controller ?? (_own ??= PageController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _shown(int page) {
    setState(() => _page = page);
    widget.onPageChanged?.call(page);
  }

  // A count that shrinks under the page on show, or an offset Flutter
  // restores, turns the pages without a word to `onPageChanged`.
  bool _laidOut(ScrollMetricsNotification notification) {
    if (notification
        case ScrollMetricsNotification(
          depth: 0,
          metrics: PageMetrics(page: final at?),
        )
        when at.round() != _page) {
      setState(() => _page = at.round());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.itemCount;
    final horizontal = widget.scrollDirection == Axis.horizontal;
    final shows =
        horizontal &&
        switch (widget.indexDisplay) {
          GlassPageIndexDisplay.never => false,
          GlassPageIndexDisplay.always => true,
          GlassPageIndexDisplay.automatic => count > 1,
        };
    final spacing = widget.pageSpacing;
    final gap = horizontal
        ? EdgeInsets.symmetric(horizontal: spacing / 2)
        : EdgeInsets.symmetric(vertical: spacing / 2);
    Widget spaced(Widget page) =>
        spacing == 0 ? page : Padding(padding: gap, child: page);
    final builder = widget._itemBuilder;
    Widget pages = PageView.custom(
      controller: _controller,
      scrollDirection: widget.scrollDirection,
      pageSnapping: false,
      physics: const WholePixelScrollPhysics(parent: GlassPageScrollPhysics()),
      onPageChanged: _shown,
      childrenDelegate: builder == null
          ? SliverChildListDelegate([
              for (final child in widget.children!) spaced(child),
            ])
          : SliverChildBuilderDelegate(
              (context, index) => spaced(builder(context, index)),
              childCount: count,
            ),
    );
    if (spacing > 0) {
      final spaced = pages;
      pages = ClipRect(
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              return OverflowBox(
                minWidth: size.width + gap.horizontal,
                maxWidth: size.width + gap.horizontal,
                minHeight: size.height + gap.vertical,
                maxHeight: size.height + gap.vertical,
                child: spaced,
              );
            },
          ),
        ),
      );
    }
    pages = InputRegion(
      interactions: [_hold],
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: _laidOut,
        child: pages,
      ),
    );
    if (MediaQuery.maybeOf(context) case final media?) {
      pages = MediaQuery(
        data: media.copyWith(
          gestureSettings: const DeviceGestureSettings(
            touchSlop: GlassPageView._touchSlop,
          ),
        ),
        child: pages,
      );
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        pages,
        if (shows)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: GlassPageControl(
                count: count,
                page: _page.clamp(0, count == 0 ? 0 : count - 1),
                backgroundStyle: widget.backgroundStyle,
                semanticLabel: widget.semanticLabel,
                onChanged: (page) => _controller.animateToPage(
                  page,
                  duration: GlassPageScrollPhysics.turnFromCodeDuration,
                  curve: GlassPageScrollPhysics.turnFromCodeCurve,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// Takes every touch on the pages and fails it at the lift without ever
// claiming it, so the pages' drag waits for its slop even with nothing
// else under the finger, as a UIKit scroll view's pan does.
final class _ArenaHold() extends Interaction {
  this : super(role: InteractionRole.content);

  @override
  InteractionUpdate handle(InteractionInput input) => switch (input) {
    PointerUpInput() || PointerCancelInput() => const InteractionUpdate(
      fails: true,
    ),
    _ => InteractionUpdate.none,
  };
}
