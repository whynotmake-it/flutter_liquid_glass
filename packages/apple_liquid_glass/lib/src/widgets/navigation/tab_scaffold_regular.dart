part of 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold.dart';

// The chrome of a regular width as the tab sidebar passport measures it on
// the 11 inch iPad Pro (iOS 27.2), unless a line says otherwise.
abstract final class _Regular() {
  static const double glyphSize = 21;

  static const double circle = 44;
  // The sidebar's button from the sidebar's trailing side, over the content
  // and beside it (iPad window passport: at 220 and 226 on a sidebar 280
  // wide).
  static const double circleEnd = 16;
  static const double circleEndBeside = 10;
  static const double rowsTop = 63;
  static const double rowInset = 20;
  static const double rowWidth = 244;
  static const double rowHeight = 44;
  static const double rowIconBox = 31;
  static const double rowIconCenter = 30;
  static const double rowTitleStart = 54;
  static const double rowIconSize = 24;
  // The 11 inch iPad Pro's width in landscape.
  static const double windowWidth = 1210;
  static final double rowEndInset =
      GlassTabLayout.defaultSidebarWidth.preferredIn(windowWidth) -
      rowInset -
      rowWidth;
  static final rowsPadding = EdgeInsetsDirectional.fromSTEB(
    rowInset,
    rowsTop,
    rowEndInset,
    rowInset,
  );

  // The rail centers its circles, the hide button's and each row's pill; a
  // row's title fades with the side's width between the sidebar's minimum
  // and the rail's, so a fold's spring dissolves it before the edge cuts
  // it, and lies on the sidebar's narrowest row's width while it does
  // (_SideWidths). The package's own.

  // A row's badge: not measured.
  static const double rowEnd = 16;

  // The selected row beside a list column: (116, 116, 128, 0.08).
  static const Color quietPill = Color(0x14747480);

  // Under a sidebar over the content: not measured, a sheet's dimming.
  static const Color dimming = Color(0x33000000);

  // One label read: 187 wide for a title about 147 wide.
  static const double accessoryHeight = 64;
  static const double accessoryInset = 20;
  static const double accessoryPadding = 20;

  static const TextStyle selectedRow = TextStyle(fontWeight: FontWeight.w500);
}

// The chrome of a regular width: the tab sidebar over the content or beside
// it, its rail beside it, or its button alone, with the content's safe area
// grown for them, and the bottom accessory over the content's bottom. The
// button's circle and the side are one glass whose frame springs between
// them, each one's content over it, clipped to it and fading with it. A
// hand on the side's edge resizes the sidebar, folds it into the rail past
// its minimum and hides the rail past its width.
class const _RegularChrome({
  // The size the scaffold lays the chrome out in.
  required final Size size,
  required final List<GlassTabDestination> items,
  required final int? selected,
  required final ValueChanged<int> onSelected,
  required final bool beside,
  required final bool sidebarShown,
  required final ValueChanged<bool> onSidebar,
  required final bool rail,
  required final ValueChanged<bool> onRail,
  // The sidebar's button: hides the side, or folds the sidebar into the
  // rail and back.
  required final _SideToggle? toggle,
  // The sidebar's width as drawn, within its limits for [size].
  required final double sidebarWidth,
  required final double minSidebarWidth,
  required final double maxSidebarWidth,
  required final double railWidth,
  required final bool hides,
  required final bool folds,
  required final ValueChanged<double> onSidebarWidth,
  required final VoidCallback onSidebarReset,
  required final bool resizable,
  // How far a floating side stands from the window's edges and the
  // content, 0 where it touches them.
  required final double margin,
  // Whether the side is a flush panel, an opaque fill the glass fades into.
  required final bool opaque,
  required final bool quiet,
  required final GlassTabBarStyle look,
  required final String? semanticLabel,
  required final Widget? accessory,
  required final GlassTabBarAction? action,
  required final Widget? header,
  required final Widget? footer,
  required final Widget? topBackground,
  required final GlassTabSidebarRowBuilder? rowBuilder,
  required final GlassTabSidebarStyle? sidebarStyle,
  required final Color background,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_RegularChrome> createState() => _RegularChromeState();
}

class _RegularChromeState() extends State<_RegularChrome> {
  late final MotionClock _clock = MotionClockScope.of(context);
  late final _hiding = GlassTabBarHiding(
    clock: _clock,
    floats: false,
    navigator: Navigator.maybeOf(context),
  );
  late final _motion = TabSidebarMotion(
    clock: _clock,
    side: widget.sidebarWidth,
    acrossRest: () => _restOver(_acrossSpan),
    downRest: () => _restOver(_downSpan),
  );
  MotionValue<double> get _across => _motion.across;
  MotionValue<double> get _down => _motion.down;
  MotionValue<double> get _side => _motion.side;
  late MotionSelection<GlassFrame> _frame;
  late final _buttonOpacity = MotionSelection(
    () => 1 - _shareOf(_across),
    clock: _clock,
  );
  late final _sidebarOpacity = MotionSelection(
    () => _shareOf(_down),
    clock: _clock,
  );
  late final _dimming = MotionSelection(
    () => _shareOf(_down) * _widths.openAt(_side.value),
    clock: _clock,
  );
  late final _dismiss = TapInteraction(onTap: (_) => widget.onSidebar(false));
  // The content's leading inset, made for whether the side stands beside
  // the content and whether the layout is beside.
  late MotionSelection<double> _inset;
  late MotionSelection<double> _accessoryShift;
  (bool, bool, double)? _insetFor;
  // The hand on the side's edge, through the side's forms.
  ColumnFold? _fold;
  bool? _rail;

  _Place? _place;
  bool? _toSidebar;
  bool _beside = false;
  // Whether the glass rests at the button or the side, and whether the
  // side's width rests.
  bool _morphed = true;
  bool _sized = true;
  bool _aiming = false;

  List<MotionValue<double>> get _values => [_across, _down, _side];

  static double _shareOf(MotionValue<double> value) =>
      value.value.clamp(0.0, 1.0);

  // A progress rests where the glass it moves over [span] stops moving.
  static double _restOver(double span) => MotionRest.scale(span);

  double get _acrossSpan {
    final place = _place;
    if (place == null) return 0;
    final width = _side.target;
    final left = place.rtl
        ? place.size.width - place.margin - width
        : place.margin;
    return math.max(
      (left - place.button.left).abs(),
      (width - place.button.width).abs(),
    );
  }

  double get _downSpan {
    final place = _place;
    if (place == null) return 0;
    return math.max(
      (place.button.top - place.margin).abs(),
      (place.size.height - 2 * place.margin - place.button.height).abs(),
    );
  }

  // The glass at the progress of [_across] and [_down] between the button
  // and the side of [place]; a page that hides the tab bar leaves the
  // button in place.
  MotionSelection<GlassFrame> _frameAt(_Place place) => MotionSelection(() {
    final button = place.button;
    final size = place.size;
    final margin = place.margin;
    final across = _across.value;
    final down = _down.value;
    final side = _side.value;
    final width = button.width + (side - button.width) * across;
    final height =
        button.height + (size.height - 2 * margin - button.height) * down;
    final start = place.rtl ? size.width - margin - side : margin;
    final left = button.left + (start - button.left) * across;
    final grown = _shareOf(_down);
    final tint = place.tint;
    return GlassFrame(
      shape: LiquidRoundedSuperellipse(
        radius: math.min(
          _lerp(_Regular.circle / 2, place.radius, grown),
          math.min(width, height) / 2,
        ),
      ),
      rect: Rect.fromLTWH(
        left,
        button.top + (margin - button.top) * down,
        width,
        height,
      ),
      tint: tint,
      tintAmount: tint == null ? 1 : grown,
      opacity: place.opaque ? 1 - grown : 1,
    );
  }, clock: _clock);

  // The window buttons the content's bars start past while the side leaves
  // its button at [button] on their row: the button, at the edge it stands
  // at, and the window's own at the other edge where their line runs
  // through the row.
  GlassWindowControls _buttonReserve(Rect button, {required bool rtl}) {
    final controls = GlassEnvironment.of(context).windowControls;
    final onRow = BarRoom.controlsCross(
      context,
      top: button.top,
      height: GlassNavigationBar.heightOf(context),
    );
    return GlassWindowControls(
      left: rtl ? (onRow ? controls.left : null) : button.right,
      right: rtl
          ? widget.size.width - button.left
          : (onRow ? controls.right : null),
      lineCenter: button.center.dy,
    );
  }

  // Sends the glass to the side or the button: at once on the first build and
  // on a change between over and beside (a rotated window is laid out
  // anew), else on the morph's springs.
  void _aim({required bool toSidebar, required bool beside}) {
    final first = _toSidebar == null;
    if (first) {
      for (final value in _values) {
        value.addListener(_rest);
      }
    }
    final turned = _toSidebar != toSidebar;
    final jump = first || beside != _beside;
    _toSidebar = toSidebar;
    _beside = beside;
    _aiming = true;
    final now = _clock.now;
    if (jump) {
      _motion.jump(now, toSidebar: toSidebar);
      _morphed = true;
    } else if (turned) {
      _motion.morph(now, toSidebar: toSidebar);
      _morphed = _across.settledAt(now) && _down.settledAt(now);
    }
    _aiming = false;
  }

  void _rest() {
    if (_aiming) return;
    final now = _clock.now;
    final morphed =
        _morphed || (_across.settledAt(now) && _down.settledAt(now));
    final sized = _sized || (_fold == null && _side.settledAt(now));
    if (morphed == _morphed && sized == _sized) return;
    setState(() {
      _morphed = morphed;
      _sized = sized;
    });
  }

  // The content's leading inset: the side's width beside the content, and
  // no more than the rail's where the sidebar would cover the content.
  MotionSelection<double> _insetAt({
    required bool placed,
    required bool beside,
    required double margin,
  }) => MotionSelection(() {
    if (!placed) return 0.0;
    final side = _side.value;
    return (beside ? side : math.min(side, widget.railWidth)) + 2 * margin;
  }, clock: _clock);

  // How far the bottom accessory moves toward the trailing side: beside, as
  // far as the content; over the content, past the side as the glass grows
  // into it, so it stands in the middle of what the side leaves, above the
  // dimming (tab bar minimize passport, an iPad's sidebar over the content).
  MotionSelection<double> _accessoryShiftAt({
    required bool beside,
    required double margin,
  }) => beside
      ? _inset
      : MotionSelection(
          () => (_side.value + 2 * margin) * _shareOf(_down),
          clock: _clock,
        );

  // Sends the side to the rail's width or the sidebar's: on the fold's
  // spring when the form turns, at once otherwise. A hand on the edge
  // moves it alone.
  void _aimSide({required bool rail, required double width}) {
    final to = rail ? widget.railWidth : width;
    final turned = _rail != null && _rail != rail;
    _rail = rail;
    if (_fold != null || _side.target == to) return;
    _aiming = true;
    if (turned) {
      _motion.fold(_clock.now, to: to);
      _sized = false;
    } else {
      _motion.jumpSide(_clock.now, to: to);
    }
    _aiming = false;
  }

  _SideWidths get _widths =>
      _SideWidths(rail: widget.railWidth, minimum: widget.minSidebarWidth);

  // The side's forms the layout offers, narrowest first: hidden (its button
  // alone), the rail and the sidebar.
  List<_SideForm> get _kinds => [
    if (widget.hides) _SideForm.hidden,
    if (widget.folds) _SideForm.rail,
    _SideForm.sidebar,
  ];

  List<ColumnForm> get _forms => [
    for (final kind in _kinds)
      switch (kind) {
        _SideForm.hidden => const ColumnForm(width: 0),
        _SideForm.rail => ColumnForm(width: widget.railWidth),
        _SideForm.sidebar => ColumnForm(
          width: widget.sidebarWidth,
          min: widget.minSidebarWidth,
          max: widget.maxSidebarWidth,
        ),
      },
  ];

  // The form the side is drawn in; the scaffold draws only a form the
  // layout offers.
  _SideForm get _kind => !widget.sidebarShown
      ? _SideForm.hidden
      : widget.rail
      ? _SideForm.rail
      : _SideForm.sidebar;

  int get _form => _kinds.indexOf(_kind);

  double get _formWidth => switch (_kind) {
    _SideForm.hidden => 0,
    _SideForm.rail => widget.railWidth,
    _SideForm.sidebar => widget.sidebarWidth,
  };

  // Writes a change of the side's form, or of the sidebar's width, between
  // the forms at [from] and [to] of [_kinds].
  void _go(int from, int to, double width) {
    final kinds = _kinds;
    final was = kinds[from];
    final now = kinds[to];
    if (now == was) {
      if (now == _SideForm.sidebar && width != widget.sidebarWidth) {
        widget.onSidebarWidth(width);
      }
    } else if (now == _SideForm.hidden) {
      widget.onSidebar(false);
    } else if (was == _SideForm.hidden) {
      widget.onSidebar(true);
    } else {
      widget.onRail(now == _SideForm.rail);
    }
  }

  void _dragStarted() {
    final form = _form;
    setState(() {
      _fold = ColumnFold(_forms, form: form, width: _formWidth);
      _sized = false;
    });
  }

  // The side follows the hand 1:1 while it rests, and a fold springs it to
  // its new form's width; a hand that moves on while the spring runs aims
  // the spring again.
  void _dragged(double travel) {
    final fold = _fold;
    if (fold == null) return;
    final from = fold.form;
    final folded = fold.update(travel);
    final to = fold.form;
    if (_kinds[to] != _SideForm.hidden) {
      _aiming = true;
      final now = _clock.now;
      if (folded || !_side.settledAt(now)) {
        _motion.fold(now, to: fold.width);
      } else {
        _motion.jumpSide(now, to: fold.width);
      }
      _aiming = false;
    }
    if (folded) _go(from, to, fold.width);
  }

  // Writes the sidebar's width where the hand let it go, unless it came
  // back to the width it had.
  void _released() {
    final fold = _fold;
    if (fold == null || !mounted) return;
    setState(() {
      _fold = null;
      _sized = _side.settledAt(_clock.now);
    });
    // The side jumps back to the width the scaffold has, which a width the
    // app takes replaces before the next frame draws.
    _aimSide(rail: widget.rail, width: widget.sidebarWidth);
    if (fold.form == fold.forms.length - 1 &&
        fold.width != fold.forms.last.width) {
      widget.onSidebarWidth(fold.width);
    }
  }

  ColumnFoldStep _stepped(double by) =>
      ColumnFold.step(_forms, form: _form, width: _formWidth, by: by);

  void _step(ValueCommand command) {
    final form = _form;
    final shape = _forms[form];
    final from = _formWidth;
    final by = GlassColumnDivider.stepOf(
      command,
      width: widget.size.width,
      from: from,
      min: shape.min,
      max: shape.max,
    );
    if (by == 0) return;
    final to = _stepped(by);
    _go(form, to.form, to.width);
  }

  Widget _edge({required bool rtl}) {
    final strings = GlassLocalizations.of(context);
    final room = widget.size.width;
    String value(double width) =>
        strings.percentValue(room > 0 ? width / room : 0);
    final step = GlassColumnDivider.keyStepOf(room);
    return Positioned.fill(
      key: const ValueKey('edge'),
      child: CustomSingleChildLayout(
        delegate: _SideLayout(
          _side,
          rtl: rtl,
          margin: widget.margin,
          edge: true,
        ),
        child: GlassColumnDivider(
          range: AdjustRange.of(
            _formWidth,
            min: _forms.first.min,
            max: widget.maxSidebarWidth,
          ),
          value: value(_formWidth),
          increasedValue: value(_stepped(step).width),
          decreasedValue: value(_stepped(-step).width),
          onDragStart: _dragStarted,
          onDragUpdate: _dragged,
          onDragEnd: _released,
          onStep: _step,
          onReset: widget.onSidebarReset,
        ),
      ),
    );
  }

  void _aimAll() {
    _aimSide(rail: widget.rail, width: widget.sidebarWidth);
    _aim(toSidebar: widget.sidebarShown, beside: widget.beside);
  }

  @override
  void initState() {
    super.initState();
    _aimAll();
  }

  @override
  void didUpdateWidget(_RegularChrome oldWidget) {
    super.didUpdateWidget(oldWidget);
    _aimAll();
  }

  @override
  void dispose() {
    if (_toSidebar != null) {
      for (final value in _values) {
        value.removeListener(_rest);
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = widget.size;
    final shown = widget.sidebarShown;
    final rail = widget.rail;
    final beside = widget.beside;
    final placed = shown && (beside || rail);
    final top = media.padding.top;
    final accessory = widget.accessory;
    final bottom = accessory == null
        ? media.padding.bottom
        : BarRoom.clearOf(
            context,
            inset: _Regular.accessoryInset,
            height: _Regular.accessoryHeight,
          );
    final action = widget.action;
    final rtl = context.isRightToLeft;
    final (top: rowTop, :sides) = BarRoom.navigationRowOf(context);
    final button = Rect.fromLTWH(
      rtl ? size.width - sides.right - _Regular.circle : sides.left,
      rowTop,
      _Regular.circle,
      _Regular.circle,
    );
    final sideLook = _sidebarLook(context, widget.sidebarStyle);
    final place = (
      button: button,
      size: size,
      rtl: rtl,
      margin: widget.margin,
      radius: widget.margin > 0 ? _floatingRadius(context, widget.margin) : 0.0,
      opaque: widget.opaque,
      tint: widget.opaque || sideLook.backgroundColor == null
          ? null
          : GlassDynamicColor.resolve(sideLook.backgroundColor!, context),
    );
    if (place != _place) {
      _place = place;
      _frame = _frameAt(place);
    }
    final margin = widget.margin;
    if ((placed, beside, margin) != _insetFor) {
      _insetFor = (placed, beside, margin);
      _inset = _insetAt(placed: placed, beside: beside, margin: margin);
      _accessoryShift = _accessoryShiftAt(beside: beside, margin: margin);
    }
    final withButton = !shown || !_morphed;
    final withSidebar = shown || !_morphed;
    final over = !beside && withSidebar && (!rail || !_sized);
    return MotionScope(
      motion: _motion,
      child: ChromeHost(
        edges: ChromeEdges(
          top: null,
          topExtent: top,
          scrolledUnderAfter: 0,
          bottom: null,
          bottomExtent: bottom,
          background: widget.background,
        ),
        tabBar: _hiding,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _SideInset(
              inset: _inset,
              child: MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(top: top, bottom: bottom),
                ),
                // Beside the side's button the content's bars start past it.
                child: GlassEnvironmentOverride(
                  windowControls: placed
                      ? null
                      : _buttonReserve(button, rtl: rtl),
                  child: widget.child,
                ),
              ),
            ),
            if (over)
              Positioned.fill(
                key: const ValueKey('dimming'),
                child: _leaving(
                  !shown || rail,
                  MotionTransition(
                    opacity: _dimming,
                    child: InputRegion(
                      interactions: [_dismiss],
                      semantics: SemanticsProperties(
                        label: GlassLocalizations.of(context).hideSidebarLabel,
                        button: true,
                      ),
                      child: const ColoredBox(color: _Regular.dimming),
                    ),
                  ),
                ),
              ),
            if (accessory != null)
              PositionedDirectional(
                key: const ValueKey('accessory'),
                start: 0,
                end: 0,
                bottom: BarRoom.bottomOf(
                  context,
                  inset: _Regular.accessoryInset,
                ),
                height: _Regular.accessoryHeight,
                child: CustomSingleChildLayout(
                  delegate: _InsetShift(_accessoryShift, settled: 0, rtl: rtl),
                  child: Center(child: _RegularAccessory(child: accessory)),
                ),
              ),
            Positioned.fill(
              key: const ValueKey('glass'),
              child: GlassSurface.live(
                role: GlassRole.bar,
                frame: _frame,
                glass: Glass.regular(
                  tint: widget.look.backgroundColor?.resolve(const {}),
                ),
                child: const SizedBox.expand(),
              ),
            ),
            if (widget.opaque)
              Positioned.fill(
                key: const ValueKey('panel'),
                child: CustomPaint(
                  painter: _FlushPanel.of(
                    context,
                    sideLook,
                    fill: widget.background,
                    frame: _frame,
                    grown: _sidebarOpacity,
                  ),
                ),
              ),
            Positioned.fill(
              key: const ValueKey('content'),
              child: ClipRect(
                clipper: _FrameClip(_frame),
                clipBehavior: _morphed && _sized ? Clip.none : Clip.hardEdge,
                child: Stack(
                  children: [
                    if (withButton)
                      Positioned.fromRect(
                        key: const ValueKey('button'),
                        rect: button,
                        child: MotionTransition(
                          opacity: _buttonOpacity,
                          child: _leaving(
                            shown,
                            _SidebarButton(
                              onPressed: () => widget.onSidebar(true),
                              look: widget.look,
                            ),
                          ),
                        ),
                      ),
                    if (withSidebar)
                      Positioned.fill(
                        key: const ValueKey('sidebar'),
                        child: CustomSingleChildLayout(
                          delegate: _SideLayout(
                            _side,
                            rtl: rtl,
                            margin: widget.margin,
                          ),
                          child: MotionTransition(
                            opacity: _sidebarOpacity,
                            child: _leaving(
                              !shown,
                              GlassTabSidebar(
                                destinations: widget.items,
                                selectedIndex: widget.selected,
                                onDestinationSelected: widget.onSelected,
                                quietSelection: widget.quiet,
                                style: widget.sidebarStyle,
                                header: widget.header,
                                footer: widget.footer,
                                topBackground: widget.topBackground,
                                rowBuilder: widget.rowBuilder,
                                action: action,
                                onToggle: widget.toggle?.onPressed,
                                toggleSemanticLabel:
                                    widget.toggle?.semanticLabel,
                                railWidth: widget.railWidth,
                                minimumWidth: widget.minSidebarWidth,
                                panel: null,
                                besideContent: beside,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (widget.resizable && (shown || _fold != null)) _edge(rtl: rtl),
          ],
        ),
      ),
    );
  }
}
