part of 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold.dart';

/// The tab sidebar of a [GlassTabScaffold] as a block of its own, for an
/// app that lays out its own shell: its button at the top, then a row per
/// destination, the selected one a tint pill with its content in the color
/// that reads on it ([GlassThemeData.primaryContrastingColor]).
///
/// UIKit: the sidebar of `UITabBarController` with the `sidebarAdaptable`
/// mode. SwiftUI: `TabView` with `.sidebarAdaptable`. Flutter: an extended
/// `NavigationRail`.
///
/// ```dart
/// GlassTabSidebar(
///   destinations: const [
///     GlassTabDestination(
///       icon: Icon(CupertinoIcons.house),
///       label: Text('Home'),
///     ),
///     GlassTabDestination(
///       icon: Icon(CupertinoIcons.person),
///       label: Text('Profile'),
///       atSidebarEnd: true,
///     ),
///   ],
///   selectedIndex: tab,
///   onDestinationSelected: (index) => setState(() => tab = index),
/// )
/// ```
///
/// The sidebar lays its rows out for the width it is given and fills the
/// height. As wide as [railWidth] or narrower it is a rail: the button and
/// each row's pill are circles around their glyphs, and the titles are
/// gone. From [minimumWidth] it is the sidebar, and between the two the
/// titles open, so a shell that springs the width between them folds the
/// sidebar into its rail as [GlassTabScaffold] does; the scaffold's
/// [GlassColumnDivider] is the edge a hand drags. The rows start below the
/// safe area, a rail's below the window buttons on its side too
/// ([GlassWindowControls]), and scroll where the sidebar is too short for
/// them.
///
/// [header] stands above the rows and [footer] at the bottom, under the
/// destinations with [GlassTabDestination.atSidebarEnd]; both are as wide
/// as the rows, and fade and fold away toward the rail. [topBackground]
/// fills the band above the rows, where the sidebar's button stands. The
/// [action] is a row after the tabs, or before them with
/// [GlassTabBarAction.atSidebarStart], its
/// [GlassTabBarAction.semanticLabel] for a title. With [quietSelection],
/// the selected row is a gray pill with its content in its own colors, as
/// UIKit draws it while the tab shows its list beside its pages.
///
/// The rows are [GlassTabSidebarRow]s unless [rowBuilder] draws them an
/// app's own way: the sidebar keeps laying them out, folding them into the
/// rail and taking their input, and the builder draws what stands in each.
///
/// The sidebar stands on its [panel], which fills its box: glass by
/// default, an opaque fill with a hairline on its trailing side
/// ([GlassTabSidebarPanel.flush]), or glass with rounded corners that a
/// shell stands away from the window's edges
/// ([GlassTabSidebarPanel.floating]). Without one the rows stand on what
/// the shell draws under them, as the scaffold's stand on the glass that
/// morphs from its button.
///
/// The tabs' rows are one Tab stop, entered at the selected row; the up
/// and down arrows move the focus to the row above or below and select its
/// tab, skipping disabled ones, Home and End to the first and the last,
/// and the focused row scrolls into view. Accessibility reads each row as
/// a button of one choice. The [action] and the button at the top are
/// stops of their own. UIKit's sidebar under a keyboard is not measured,
/// nor is its selected row on a light tint, which takes the prominent glass
/// button's rule for white or black content.
///
/// See also:
///
///  * [GlassTabScaffold], which holds one beside its tabs.
///  * [GlassTabBar], the same destinations in a bar.
///  * [GlassTabSidebarStyle], its look.
///  * [GlassColumnDivider], the edge a hand drags.
class const GlassTabSidebar({
  /// The tabs, each a row.
  required final List<GlassTabDestination> destinations,

  /// The position of the selected tab in [destinations], or null for none.
  required final int? selectedIndex,

  /// Called with the position of the tab a row selects, the selected one
  /// too; null disables the rows.
  required final ValueChanged<int>? onDestinationSelected,

  /// Whether the selected row is a gray pill with its content in its own
  /// colors rather than a tint pill with content that reads on the tint.
  final bool quietSelection = false,

  /// The look of the rows, over the theme's [GlassTabSidebarStyle] and the
  /// defaults; the sidebar lays its rows out by its row height and padding.
  final GlassTabSidebarStyle? style,

  /// Builds each row, the action's too, in place of a [GlassTabSidebarRow];
  /// null for that row.
  ///
  /// A row is as tall as the builder makes it and as wide as the sidebar
  /// within its insets, a circle's width on the rail. The sidebar makes it
  /// one button: a tap or the keys select its tab, and accessibility reads
  /// it as the tab. The builder draws the selection, the press, hover and
  /// focus of [GlassTabSidebarRowDetails.states], and the fold of
  /// [GlassTabSidebarRowDetails.open]; what it draws is read too unless it
  /// is excluded from semantics, as [GlassTabSidebarRow] excludes the title
  /// the tab is read by. A control of this package inside a row takes its
  /// own touches and leaves the tab unselected, as a button in a UIKit cell
  /// does; a Flutter gesture detector sees a touch as the row does.
  final GlassTabSidebarRowBuilder? rowBuilder,

  /// What stands above the rows, such as the app's name, or null.
  final Widget? header,

  /// What stands at the bottom, such as the account, or null.
  final Widget? footer,

  /// What fills the band at the top, above the rows, under the window buttons
  /// and the sidebar's button, such as an app's area that drags its window, or
  /// null.
  ///
  /// The band takes every hit its button and this leave, as a bar does: a row
  /// scrolled under it is not pressed there, nor is what lies under the
  /// sidebar.
  final Widget? topBackground,

  /// The action of a row of its own, or null.
  final GlassTabBarAction? action,

  /// Called when the sidebar's button at the top is pressed, which hides
  /// the sidebar or folds it into the rail; null leaves the button out.
  final VoidCallback? onToggle,

  /// What accessibility reads for the sidebar's button; null reads Show
  /// Sidebar on the rail and Hide Sidebar elsewhere.
  final String? toggleSemanticLabel,

  /// The width at which, and below which, the sidebar is a rail.
  final double railWidth = GlassTabLayout.defaultRailWidth,

  /// The width from which the sidebar shows its titles, or null for the
  /// narrowest of [GlassTabLayout.defaultSidebarWidth].
  final double? minimumWidth,

  /// What the sidebar stands on, filling its box, or null for nothing: a
  /// floating panel's corners are concentric with the window's
  /// ([GlassEnvironment.windowCornerRadius]) at
  /// [GlassTabLayout.defaultSidebarMargin] from its edges, where they are
  /// known.
  ///
  /// [GlassTabSidebarStyle.backgroundColor] fills a flush panel, the system
  /// background by default, and tints a glass one.
  final GlassTabSidebarPanel? panel = GlassTabSidebarPanel.glass,

  /// Whether the sidebar stands beside the content, as a `GlassTabScaffold`'s
  /// does in a wide window, rather than over it: its button at the top then
  /// stands 10 points from its trailing side instead of 16 (iPad window
  /// passport).
  final bool besideContent = false,
  super.key,
}) extends StatefulWidget {
  /// Creates a sidebar of [destinations].
  this;

  /// A style from plain values; a null value leaves the field to the theme,
  /// then the default.
  static GlassTabSidebarStyle styleFrom({
    Color? backgroundColor,
    Color? separatorColor,
    Color? indicatorColor,
    Color? quietIndicatorColor,
    Color? foregroundColor,
    Color? selectedForegroundColor,
    Color? iconColor,
    Color? selectedIconColor,
    Color? overlayColor,
    TextStyle? textStyle,
    TextStyle? selectedTextStyle,
    double? iconSize,
    double? rowHeight,
    EdgeInsetsDirectional? padding,
  }) {
    WidgetStateProperty<T?>? selectable<T>(T? any, T? selected) =>
        any == null && selected == null
        ? null
        : WidgetStateMapper<T?>({
            WidgetState.selected: selected,
            WidgetState.any: any,
          });
    return GlassTabSidebarStyle(
      backgroundColor: backgroundColor,
      separatorColor: separatorColor,
      indicatorColor: indicatorColor,
      quietIndicatorColor: quietIndicatorColor,
      foregroundColor: selectable(foregroundColor, selectedForegroundColor),
      iconColor: selectable(iconColor, selectedIconColor),
      overlayColor: overlayColor == null
          ? null
          : WidgetStateMapper<Color?>({WidgetState.pressed: overlayColor}),
      textStyle: selectable(textStyle, selectedTextStyle),
      iconSize: iconSize,
      rowHeight: rowHeight,
      padding: padding,
    );
  }

  // How far the rail's items drop below the window buttons on its side: the
  // rail is too narrow for its first item beside them, so it starts below
  // their row.
  static double _railDrop(BuildContext context) {
    final buttons = GlassEnvironment.of(context).windowControls;
    final reach = context.isRightToLeft ? buttons.right : buttons.left;
    if (reach == null) return 0;
    final top = MediaQuery.paddingOf(context).top;
    return math.max(
      0,
      buttons.lineBelow(top) + GlassWindowControls.rowCenter - top,
    );
  }

  @override
  State<GlassTabSidebar> createState() => _GlassTabSidebarState();
}

class _GlassTabSidebarState() extends State<GlassTabSidebar> {
  final _zones = InputZonesController<int>();
  final _scroll = ScrollController();
  final _layouts = ValueNotifier<int>(0);
  late final _frames = Listenable.merge([_scroll, _layouts]);
  final _host = GlobalKey(debugLabel: 'sidebar rows');
  final _rows = <int, GlobalKey>{};
  final _presses = <int, List<Interaction>>{};
  // The action row's states where the action brings no controller.
  WidgetStatesController? _ownActionStates;
  int? _revealed;

  @override
  void initState() {
    super.initState();
    _zones.addListener(_reveal);
  }

  // A row taken away keeps no key: its element is gone before its zone
  // last asks for its frame.
  @override
  void didUpdateWidget(GlassTabSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = widget.destinations.length;
    _rows.removeWhere((index, _) => index >= count);
    _presses.removeWhere((index, _) => index >= count);
  }

  @override
  void dispose() {
    _zones.dispose();
    _scroll.dispose();
    _layouts.dispose();
    _ownActionStates?.dispose();
    super.dispose();
  }

  GlobalKey _rowKey(int index) => _rows.putIfAbsent(index, GlobalKey.new);

  // The rows' zones lie over the scroll view, not in it, so the focus does
  // not scroll a row into view by itself.
  void _reveal() {
    final zone = _zones.focusedZone;
    if (zone == _revealed) return;
    _revealed = zone;
    final row = zone == null ? null : _rows[zone]?.currentContext;
    if (row == null) return;
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      unawaited(Scrollable.ensureVisible(row, alignmentPolicy: policy));
    }
  }

  void _measured(double t, Size size) => _layouts.value++;

  InputZoneFrame? _frameOf(int index) {
    final host = _host.currentContext?.findRenderObject();
    final row = _rows[index]?.currentContext?.findRenderObject();
    if (host is! RenderBox ||
        row is! RenderBox ||
        !host.hasSize ||
        !row.hasSize ||
        !row.attached) {
      return null;
    }
    return InputZoneFrame(
      MatrixUtils.transformRect(
        row.getTransformTo(host),
        Offset.zero & row.size,
      ),
      borderRadius: BorderRadius.circular(row.size.height / 2),
    );
  }

  InputZone<int> _zone(int index) {
    final destination = widget.destinations[index];
    return InputZone<int>(
      id: index,
      interactions: _presses[index] ??= [
        PressInteraction(
          role: InteractionRole.content,
          onTap: (t) => widget.onDestinationSelected?.call(index),
        ),
      ],
      enabled: widget.onDestinationSelected != null && destination.enabled,
      semantics: SemanticsProperties(
        label: destination.semanticLabel ?? glassLabelTextOf(destination.label),
        value: switch (destination.badge) {
          final GlassBadge badge => badge.semanticsValue(context),
          _ => null,
        },
        button: true,
        selected: index == widget.selectedIndex,
        inMutuallyExclusiveGroup: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = _sidebarLook(context, widget.style);
    final rows = LayoutBuilder(
      builder: (context, constraints) => _build(context, constraints, look),
    );
    final panel = widget.panel;
    if (panel == null) return rows;
    final fill = look.backgroundColor;
    if (panel == GlassTabSidebarPanel.flush) {
      return CustomPaint(
        painter: _FlushPanel.of(
          context,
          look,
          fill: GlassColors.systemBackground,
        ),
        child: rows,
      );
    }
    return GlassSurface(
      role: GlassRole.bar,
      shape: LiquidRoundedSuperellipse(
        radius: panel == GlassTabSidebarPanel.floating
            ? _floatingRadius(context, GlassTabLayout.defaultSidebarMargin)
            : 0,
      ),
      glass: Glass.regular(
        tint: fill == null ? null : GlassDynamicColor.resolve(fill, context),
      ),
      child: rows,
    );
  }

  Widget _build(
    BuildContext context,
    BoxConstraints constraints,
    GlassTabSidebarStyle look,
  ) {
    final padding = MediaQuery.paddingOf(context);
    final tint = GlassTheme.tintOf(context);
    final room = look.room;
    final widths = _SideWidths(
      rail: widget.railWidth,
      minimum:
          widget.minimumWidth ?? GlassTabLayout.defaultSidebarWidth.minimum,
    );
    final width = constraints.maxWidth;
    final open = widths.openAt(width);
    final railInset = widths.railInset(look.height);
    final top = padding.top + GlassTabSidebar._railDrop(context) * (1 - open);
    final start = _lerp(railInset, room.start, open);
    final end = _lerp(railInset, room.end, open);
    final openWidth = widths.narrowestRow(room);
    final destinations = widget.destinations;
    final rowBuilder = widget.rowBuilder ?? _defaultRow;
    Widget tab(int index) => KeyedSubtree(
      key: _rowKey(index),
      child: rowBuilder(
        context,
        GlassTabSidebarRowDetails(
          destination: destinations[index],
          index: index,
          selected: index == widget.selectedIndex,
          quietSelection: widget.quietSelection,
          states: _zones.states(index),
          open: open,
          openWidth: openWidth,
          style: look,
        ),
      ),
    );

    Widget slot(Widget child) => _SideSlot(
      open: open,
      width: math.max(width - start - end, openWidth),
      child: child,
    );
    final action = widget.action;
    final actionStates = action == null
        ? null
        : action.statesController ??
              (_ownActionStates ??= WidgetStatesController());
    final actionRow = action == null
        ? null
        : RawGlassButton(
            onPressed: action.onPressed,
            semanticLabel: action.semanticLabel,
            statesController: actionStates,
            focusNode: action.focusNode,
            builder: (context, details) => details.label,
            child: rowBuilder(
              context,
              GlassTabSidebarRowDetails(
                destination: GlassTabDestination(
                  icon: action.icon,
                  label: Text(action.semanticLabel),
                ),
                index: null,
                selected: false,
                quietSelection: widget.quietSelection,
                states: actionStates!,
                open: open,
                openWidth: openWidth,
                style: look,
              ),
            ),
          );
    final first = action?.atSidebarStart ?? false;
    final ends = [
      for (final (index, destination) in destinations.indexed)
        if (destination.atSidebarEnd) index,
    ];
    final leads = [
      for (final (index, destination) in destinations.indexed)
        if (!destination.atSidebarEnd) index,
    ];
    final header = widget.header;
    final footer = widget.footer;
    final rowsTop = top + room.top;
    final rowsBottom = padding.bottom + room.bottom;
    final onToggle = widget.onToggle;
    final strings = GlassLocalizations.of(context);
    final list = InputZones<int>(
      zones: [
        for (final index in [...leads, ...ends]) _zone(index),
      ],
      frameOf: _frameOf,
      frames: _frames,
      controller: _zones,
      arrows: InputZoneArrows.vertical,
      stops: InputZoneStops.one,
      current: widget.selectedIndex,
      activatesOnMove: true,
      excludeChildSemantics: false,
      child: KeyedSubtree(
        key: _host,
        // The sidebar's scroll is not the content's: the chrome's edges
        // follow the content alone.
        child: NotificationListener<Notification>(
          onNotification: (notification) {
            if (notification is ScrollMetricsNotification) _layouts.value++;
            return notification is ScrollNotification ||
                notification is ScrollMetricsNotification;
          },
          child: CustomScrollView(
            controller: _scroll,
            primary: false,
            slivers: [
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  start,
                  rowsTop,
                  end,
                  rowsBottom,
                ),
                // The end group stands at the bottom of a sidebar tall
                // enough for both groups: the column is at least as tall as
                // the room between the paddings, and asks its rows for no
                // intrinsic height.
                sliver: SliverToBoxAdapter(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight.isFinite
                          ? math.max(
                              0,
                              constraints.maxHeight - rowsTop - rowsBottom,
                            )
                          : 0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        MotionMeasure(
                          onSize: _measured,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (header != null) slot(header),
                              if (first) ?actionRow,
                              for (final index in leads) tab(index),
                              if (!first) ?actionRow,
                            ],
                          ),
                        ),
                        MotionMeasure(
                          onSize: _measured,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final index in ends) tab(index),
                              if (footer != null) slot(footer),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Stack(
      children: [
        list,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: rowsTop,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const AbsorbPointer(child: SizedBox.expand()),
              ?widget.topBackground,
            ],
          ),
        ),
        if (onToggle != null)
          PositionedDirectional(
            top: top,
            end: _lerp(
              widths.railInset(_Regular.circle),
              widget.besideContent
                  ? _Regular.circleEndBeside
                  : _Regular.circleEnd,
              open,
            ),
            child: _circle(
              onPressed: onToggle,
              semanticLabel:
                  widget.toggleSemanticLabel ??
                  (open == 0
                      ? strings.showSidebarLabel
                      : strings.hideSidebarLabel),
              color: tint,
              child: const GlassSidebarGlyph(),
            ),
          ),
      ],
    );
  }
}

// A header or footer of the sidebar: laid out no narrower than [width] and
// cut to the side, it fades and folds away with the titles toward the
// rail, where it is gone.
class const _SideSlot({
  required final double open,
  required final double width,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: open == 0,
    child: Opacity(
      opacity: open,
      child: ClipRect(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          heightFactor: open,
          child: OverflowBox(
            alignment: AlignmentDirectional.topStart,
            fit: OverflowBoxFit.deferToChild,
            minWidth: width,
            maxWidth: width,
            child: child,
          ),
        ),
      ),
    ),
  );
}

Widget _defaultRow(
  BuildContext context,
  GlassTabSidebarRowDetails details,
) => GlassTabSidebarRow(details: details);
