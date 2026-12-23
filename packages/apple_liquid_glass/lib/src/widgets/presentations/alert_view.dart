part of 'alert.dart';

// The presentation around an alert's body: the grey tint under it, the
// pop that waits for an enabled cancel action, the place (centered on a
// part of the view, or a popover at the anchor), the appear scale and the
// result.
class _AlertViewState() extends State<_AlertView> {
  late final _opacity = widget.motion.select((m) => m.opacity);
  // An alert's scale: a popover's is its core's.
  late final _scale = widget.motion.select(
    (m) => (m as AlertMotion).pose.scale,
  );
  late GlassAlertStyle _look;
  ValueListenable<bool>? _cancelEnabling;

  @override
  void initState() {
    super.initState();
    _hearCancel();
  }

  // An alert waits for its cancel action, which may be enabled while it
  // shows, before it lets a pop through.
  void _hearCancel() {
    _cancelEnabling?.removeListener(_cancelChanged);
    _cancelEnabling = _cancelOf(widget.actions)?.enabledListenable
      ?..addListener(_cancelChanged);
  }

  void _cancelChanged() => setState(() {});

  @override
  void dispose() {
    _cancelEnabling?.removeListener(_cancelChanged);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _look = _lookOf(context, widget.style);
  }

  @override
  void didUpdateWidget(_AlertView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hearCancel();
    _look = _lookOf(context, widget.style);
  }

  void _choose(GlassAlertAction action) {
    if (!action.isEnabled) return;
    PresentationHandle.of(
      context,
    ).dismiss(DismissTrigger.programmatic, action);
  }

  @override
  Widget build(BuildContext context) {
    final cancel = widget.actions
        .where((action) => action.isCancel)
        .firstOrNull;
    final builder = _look.builder;
    final Widget body;
    if (builder == null) {
      body = GlassAlert(
        title: widget.title,
        message: widget.message,
        textFields: widget.textFields,
        actions: widget.actions,
        onChosen: _choose,
        form: widget.form,
        style: widget.style,
        opacity: _opacity,
      );
    } else {
      final details = GlassAlertDetails(
        title: widget.title,
        message: widget.message,
        textFields: widget.textFields,
        actions: widget.actions,
        form: widget.form,
        opacity: _opacity,
        onChosen: _choose,
      );
      body = _AlertFieldsScope(
        hasTextFields: widget.textFields.isNotEmpty,
        child: TextFieldTapRegion(
          child: Builder(builder: (context) => builder(context, details)),
        ),
      );
    }
    return GlassTintDimming(
      progress: _opacity,
      child: PopScope(
        canPop:
            widget.form != GlassAlertForm.alert || (cancel?.isEnabled ?? true),
        child: _place(body, context),
      ),
    );
  }

  Widget _place(Widget body, BuildContext context) {
    final metrics = _look.metrics!;
    if (widget.anchor case final anchor?) {
      return RawGlassPopover(
        anchor: anchor,
        motion: widget.motion as PopoverMotion,
        permittedArrowDirections: widget.permitted,
        canOverlapAnchor: true,
        maxWidth: metrics.popoverWidth,
        defaultContentSize: null,
        glassBuilder: (context, details) => PopoverGlass(details: details),
        child: body,
      );
    }
    // A view split by a hinge keeps a centered alert on one part.
    final onPart = GlassMediaQueryDataInternal.onSubScreenOf(
      context,
      GlassInsets.paddingAboveKeyboardOf(context) +
          EdgeInsets.symmetric(vertical: metrics.safeAreaInset),
      anchorPoint: widget.anchorPoint,
    );
    return Padding(
      padding: onPart + EdgeInsets.symmetric(horizontal: metrics.screenMargin),
      child: Center(
        child: MotionTransition(scale: _scale, child: body),
      ),
    );
  }
}

// Whether the alert a builder body stands in has text fields: its
// GlassAlertActions leave the focus to the first of them.
class const _AlertFieldsScope({
  required final bool hasTextFields,
  required super.child,
}) extends InheritedWidget {
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_AlertFieldsScope>()
          ?.hasTextFields ??
      false;

  @override
  bool updateShouldNotify(_AlertFieldsScope oldWidget) =>
      hasTextFields != oldWidget.hasTextFields;
}

// What GlassAlert and GlassAlertActions share: the order and the row of the
// actions, their zones, presses, highlights and capsules.
mixin _AlertActionsHost<T extends StatefulWidget> on State<T> {
  List<GlassAlertAction> get _actions;
  GlassAlertForm get _form;
  GlassAlertStyle? get _style;
  ValueChanged<GlassAlertAction> get _onChosen;

  // Whether the enabled default action takes the focus when it is built.
  bool get _autofocus;

  late final _clock = MotionClockScope.of(context);
  final _zones = InputZonesController<int>();
  late final _mirror = ZoneStatesMirror<int>(_zones);
  final _block = GlobalKey(debugLabel: 'alert actions');
  final List<List<Interaction>> _presses = [];
  final List<GlassHighlight> _highlights = [];
  late GlassHighlightLook _highlightLook;
  late GlassAlertStyle _look;
  late GlassTextScale _text;
  late TextStyle _labelBase;
  late TextDirection _direction;
  late ({
    Color action,
    Color destructive,
    Color preferred,
    Color disabled,
    Color fill,
    Color preferredFill,
  })
  _colors;

  List<GlassAlertAction> _shown = const [];
  bool _row = false;
  Listenable? _enablings;

  GlassAlertMetrics get _metrics => _look.metrics!;

  @override
  void initState() {
    super.initState();
    _hearEnablings();
  }

  // An action whose enabled state changes while it shows draws and takes
  // taps as it now stands.
  void _hearEnablings() {
    _enablings?.removeListener(_enablingChanged);
    _enablings = Listenable.merge([
      for (final action in _actions) ?action.enabledListenable,
    ])..addListener(_enablingChanged);
  }

  void _enablingChanged() => setState(() {});

  @override
  void dispose() {
    _enablings?.removeListener(_enablingChanged);
    _mirror.dispose();
    _zones.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _deriveLook();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hearEnablings();
    _deriveLook();
  }

  // Everything a handler or a slot reads is settled where its inputs
  // change, not in build: the look, the colors and the direction from the
  // context here, the row and the order from the width in layout
  // ([_layOutActions]).
  void _deriveLook() {
    final look = _look = _lookOf(context, _style);
    _highlightLook = GlassHighlightLook.of(context);
    for (final highlight in _highlights) {
      highlight.look = _highlightLook;
    }
    _direction = Directionality.of(context);
    _text = GlassTextScale.of(
      context,
      max: _AlertLook.maxTextScale,
      role: GlassTextRole.body,
    );
    _labelBase = GlassTheme.textStyleOf(context, GlassTextRole.body);
    Color resolved(Color? color) => GlassDynamicColor.resolve(color!, context);
    _colors = (
      action: resolved(look.actionColor),
      destructive: resolved(look.destructiveActionColor),
      preferred: resolved(look.defaultActionColor),
      disabled: GlassTheme.colorsOf(context).tertiaryLabel,
      fill: resolved(look.actionFillColor),
      preferredFill: resolved(look.defaultActionFillColor),
    );
  }

  // Settles the row and the order for a block of buttons [width] wide.
  void _layOutActions(double width) {
    _row =
        _form == GlassAlertForm.alert &&
        _actions.length == 2 &&
        _fitsInRow(width);
    _shown = _ordered(_actions, row: _row, form: _form);
  }

  // Whether each label fits half the block, measured as it draws: a Text,
  // plain or rich, at the alert's text scale. Any other label has no width
  // to measure, nor has a span that holds a widget.
  bool _fitsInRow(double width) {
    final metrics = _metrics;
    final each = (width - metrics.buttonGap) / 2;
    for (final action in _actions) {
      final label = action.child;
      if (label is! Text) return false;
      final span = label.textSpan ?? TextSpan(text: label.data);
      if (!span.visitChildren((child) => child is! PlaceholderSpan)) {
        return false;
      }
      final measured = _text.measureSpan(
        span,
        _labelStyle(action),
        textDirection: _direction,
        maxLines: 1,
      );
      if (measured.size.width + 2 * metrics.buttonTextInset > each) {
        return false;
      }
    }
    return true;
  }

  TextStyle _labelStyle(GlassAlertAction action) {
    final colors = _colors;
    final color = !action.isEnabled
        ? colors.disabled
        : _tinted(action)
        ? colors.preferred
        : action.isDestructive
        ? colors.destructive
        : colors.action;
    return _text.resolve(
      _labelBase
          .merge(
            TextStyle(
              height: GlassTextRole.body.height,
              fontWeight: action.isDefaultAction
                  ? _AlertLook.preferredWeight
                  : FontWeight.w500,
            ),
          )
          .merge(_look.actionTextStyle)
          .copyWith(color: color),
    );
  }

  // The preferred action takes the tint's fill, unless it destroys: then
  // it keeps its red on the plain fill, as iOS 27 draws it.
  static bool _tinted(GlassAlertAction action) =>
      action.isDefaultAction && action.isEnabled && !action.isDestructive;

  Color _fillOf(GlassAlertAction action) =>
      _tinted(action) ? _colors.preferredFill : _colors.fill;

  void _choose(GlassAlertAction action) {
    if (!action.isEnabled) return;
    _onChosen(action);
  }

  List<Interaction> _pressOf(int index) {
    while (_presses.length <= index) {
      final i = _presses.length;
      _presses.add([
        PressInteraction(
          role: InteractionRole.content,
          onTap: (t) => _choose(_shown[i]),
        ),
      ]);
    }
    return _presses[index];
  }

  GlassHighlight _highlightOf(int index) {
    while (_highlights.length <= index) {
      _highlights.add(
        GlassHighlight(
          look: _highlightLook,
          states: _zones.states(_highlights.length),
          clock: _clock,
        ),
      );
    }
    return _highlights[index];
  }

  // Where action [index] lies in a block [width] wide.
  Rect _slot(int index, double width) {
    final metrics = _metrics;
    final height = metrics.buttonHeight;
    final gap = metrics.buttonGap;
    if (_row) {
      final each = (width - gap) / 2;
      final first = (index == 0) != (_direction == TextDirection.rtl);
      return Rect.fromLTWH(first ? 0 : each + gap, 0, each, height);
    }
    return Rect.fromLTWH(0, index * (height + gap), width, height);
  }

  BorderRadius get _buttonRadius =>
      BorderRadius.circular(_metrics.buttonHeight / 2);

  static MotionHaptic? _feedback(int action, InteractionEvent event) =>
      switch (event) {
        ScrubChangeEvent() => MotionHaptic.selection,
        _ => null,
      };

  Widget _buttons() {
    final metrics = _metrics;
    final buttons = [
      for (final (i, action) in _shown.indexed)
        _AlertButton(
          action: action,
          states: _zones.states(i),
          highlight: _highlightOf(i),
          label: _labelStyle(action),
          fill: _fillOf(action),
          height: metrics.buttonHeight,
          textInset: metrics.buttonTextInset,
        ),
    ];
    if (_row) {
      return Row(
        key: _block,
        children: [
          Expanded(child: buttons[0]),
          SizedBox(width: metrics.buttonGap),
          Expanded(child: buttons[1]),
        ],
      );
    }
    return Column(
      key: _block,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) SizedBox(height: metrics.buttonGap),
          buttons[i],
        ],
      ],
    );
  }

  Widget _zonesAround(
    Widget child, {
    required InputZoneFrame? Function(int index) frameOf,
    required Listenable frames,
    ValueChanged<int>? onReveal,
  }) {
    _mirror.update([
      for (final (i, action) in _shown.indexed)
        if (action.statesController case final controller?)
          (controller: controller, zone: i, enabled: action.isEnabled),
    ]);
    return InputZones<int>(
      zones: [
        for (final (i, action) in _shown.indexed)
          InputZone<int>(
            id: i,
            interactions: _pressOf(i),
            enabled: action.isEnabled,
            reach: glassTargetReach,
            autofocus: _autofocus && action.isDefaultAction && action.isEnabled,
            focusNode: action.focusNode,
            semantics: SemanticsProperties(
              label: glassLabelTextOf(action.child),
              button: true,
            ),
          ),
      ],
      frameOf: frameOf,
      frames: frames,
      onReveal: onReveal,
      controller: _zones,
      arrows: _row ? InputZoneArrows.horizontal : InputZoneArrows.vertical,
      slides: true,
      feedback: _feedback,
      excludeChildSemantics: false,
      child: child,
    );
  }
}

class _GlassAlertState()
    extends State<GlassAlert>
    with _AlertActionsHost<GlassAlert> {
  late final _press = GlassPressMotion(clock: _clock);
  late final _lifted = _press.selectContent();
  // A scroll of the content takes the touch from the platter and from the
  // actions, which cancels the lift and the press.
  late final List<Interaction> _platter = [
    FollowInteraction(_press, role: InteractionRole.content),
  ];
  final _scroll = ScrollController();
  // Bumped when the card's size settles, as the actions' frames read the
  // layout.
  final _layouts = ValueNotifier<int>(0);
  late final _frames = Listenable.merge([_scroll, _layouts]);
  final _card = GlobalKey(debugLabel: 'alert card');
  ValueListenable<bool>? _dismissing;
  MotionSelection<GlassFrame>? _frame;
  double? _frameRadius;
  MotionSelection<double>? _frameOpacity;

  @override
  List<GlassAlertAction> get _actions => widget.actions;

  @override
  GlassAlertForm get _form => widget.form;

  @override
  GlassAlertStyle? get _style => widget.style;

  @override
  ValueChanged<GlassAlertAction> get _onChosen => widget.onChosen;

  // A text field takes the focus first, as UIKit raises the keyboard.
  @override
  bool get _autofocus => widget.textFields.isEmpty;

  bool get _inPopover => widget.form == GlassAlertForm.popover;

  @override
  void dispose() {
    _dismissing?.removeListener(_dismissingChanged);
    _scroll.dispose();
    _layouts.dispose();
    super.dispose();
  }

  // A presentation is inert from its dismissal on; a finger already down
  // stops lifting the platter.
  void _dismissingChanged() {
    if (_dismissing!.value && _press.isPressed) {
      _press.pointerCancel(_clock.now);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dismissing = PresentationHandle.maybeOf(context)?.dismissing;
    if (!identical(dismissing, _dismissing)) {
      _dismissing?.removeListener(_dismissingChanged);
      _dismissing = dismissing?..addListener(_dismissingChanged);
    }
    _deriveFrame();
  }

  @override
  void didUpdateWidget(GlassAlert oldWidget) {
    super.didUpdateWidget(oldWidget);
    _deriveFrame();
  }

  // The platter's glass follows the opacity in the corners of the metrics.
  void _deriveFrame() {
    final radius = _metrics.cornerRadius;
    final opacity = widget.opacity;
    if (_frame != null &&
        radius == _frameRadius &&
        identical(opacity, _frameOpacity)) {
      return;
    }
    _frameRadius = radius;
    _frameOpacity = opacity;
    final shape = LiquidRoundedSuperellipse(radius: radius);
    _frame = opacity == null
        ? MotionSelection(() => GlassFrame(shape: shape), clock: _clock)
        : MotionSelection(
            () => GlassFrame(shape: shape, opacity: opacity.value),
            clock: opacity.clock,
          );
  }

  // The zones span the card outside its scroll view, which the focus and a
  // screen reader then do not scroll by themselves.
  void _reveal(int index) {
    final InputZoneFrame(:rect, clip: card) = _frameOf(index)!;
    final inset = _metrics.buttonInset;
    final by = rect.bottom > card!.bottom
        ? rect.bottom + inset - card.bottom
        : rect.top - inset - card.top;
    final position = _scroll.position;
    _scroll.jumpTo(
      (position.pixels + by).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  // Where action [index] lies in the card: its slot in the block of
  // buttons, carried by the layout and the scroll to the card's box, which
  // cuts it.
  InputZoneFrame? _frameOf(int index) {
    final card = _card.currentContext?.findRenderObject();
    final block = _block.currentContext?.findRenderObject();
    if (card is! RenderBox ||
        block is! RenderBox ||
        !card.hasSize ||
        !block.hasSize ||
        !block.attached ||
        index >= _shown.length) {
      return null;
    }
    final slot = _slot(index, block.size.width);
    final rect = MatrixUtils.transformRect(block.getTransformTo(card), slot);
    return InputZoneFrame(
      rect,
      borderRadius: _buttonRadius,
      clip: Offset.zero & card.size,
    );
  }

  @override
  Widget build(BuildContext context) {
    // As in UIKit, a touch anywhere on the alert leaves its text field
    // focused, where Flutter on a desktop drops the focus of a touch
    // outside the field.
    final card = TextFieldTapRegion(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final metrics = _metrics;
          final width = math.min(
            _inPopover ? metrics.popoverWidth : metrics.width,
            constraints.maxWidth,
          );
          _layOutActions(width - 2 * metrics.buttonInset);
          return _buildCard(width, context);
        },
      ),
    );
    return MotionScope(
      motion: _press,
      child: _inPopover
          ? card
          : MotionTransition(
              offset: _lifted.offset,
              scaleX: _lifted.scaleX,
              scaleY: _lifted.scaleY,
              child: card,
            ),
    );
  }

  Widget _buildCard(double width, BuildContext context) {
    final metrics = _metrics;
    final colors = GlassTheme.colorsOf(context);
    final label = colors.label;
    final title = widget.title;
    final message = widget.message;
    final both = title != null && message != null;
    Widget text(
      GlassTextRole role,
      TextStyle own,
      TextStyle? look,
      Widget child,
    ) => GlassDefaultTextStyle(
      role: role,
      style: own.merge(look),
      maxTextScale: _AlertLook.maxTextScale,
      child: child,
    );

    final header = <Widget>[
      if (title != null)
        text(
          GlassTextRole.headline,
          TextStyle(
            height: GlassTextRole.headline.height,
            fontWeight: both ? FontWeight.w600 : _AlertLook.singleHeaderWeight,
            color: label,
          ),
          _look.titleTextStyle,
          title,
        ),
      if (both) SizedBox(height: metrics.titleGap),
      if (message != null)
        text(
          both ? GlassTextRole.subheadline : GlassTextRole.body,
          both
              ? TextStyle(
                  height: _AlertLook.messageHeight,
                  color: colors.secondaryLabel,
                )
              : TextStyle(height: GlassTextRole.body.height, color: label),
          _look.messageTextStyle,
          message,
        ),
    ];
    final headerBottom = both
        ? metrics.headerBottom
        : metrics.singleHeaderBottom;
    final content = Padding(
      padding: EdgeInsets.only(
        top: header.isNotEmpty ? metrics.headerTop : 0,
        bottom: metrics.buttonInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                left: metrics.textInset,
                right: metrics.textInset,
                bottom: headerBottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: header,
              ),
            ),
          if (widget.textFields.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: header.isEmpty ? 0 : metrics.fieldsTop - headerBottom,
                left: metrics.fieldInset,
                right: metrics.fieldInset,
              ),
              child: GlassAlertFields(fields: widget.textFields),
            ),
          if (_shown.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: widget.textFields.isEmpty
                    ? metrics.buttonInset
                    : metrics.buttonsBelowFields,
                left: metrics.buttonInset,
                right: metrics.buttonInset,
              ),
              child: _buttons(),
            ),
        ],
      ),
    );
    // The zones span the card, outside its scroll view, where a press is
    // not held back for the scroll; the platter's lift sits below them, as
    // a region above them would answer their Space and Enter.
    return _text.apply(
      _zonesAround(
        _inPopover
            ? _measured(width, content)
            : InputRegion(
                interactions: _platter,
                child: _measured(width, content),
              ),
        frameOf: _frameOf,
        frames: _frames,
        onReveal: _reveal,
      ),
    );
  }

  Widget _faded(Widget child) => switch (widget.opacity) {
    final opacity? => MotionTransition(opacity: opacity, child: child),
    null => child,
  };

  Widget _measured(double width, Widget content) {
    final scrolled = Stack(
      children: [
        ListView(
          controller: _scroll,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const ClampingScrollPhysics(),
          children: [content],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _AlertLook.scrollEdgeHeight,
          child: IgnorePointer(
            child: CustomPaint(painter: _ScrollEdge(_scroll)),
          ),
        ),
      ],
    );
    return MotionMeasure(
      onSize: (t, size) => _layouts.value++,
      child: SizedBox(
        key: _card,
        width: width,
        // A popover clips its content to its body.
        child: _inPopover
            ? _faded(scrolled)
            : Stack(
                children: [
                  Positioned.fill(
                    child: GlassSurface.live(
                      role: GlassRole.panel,
                      frame: _frame!,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  _faded(
                    ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(
                        _metrics.cornerRadius,
                      ),
                      child: scrolled,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GlassAlertActionsState()
    extends State<GlassAlertActions>
    with _AlertActionsHost<GlassAlertActions> {
  // Bumped when the block's size settles, as the zones' frames read the
  // layout.
  final _layouts = ValueNotifier<int>(0);

  @override
  List<GlassAlertAction> get _actions => widget.actions;

  @override
  GlassAlertForm get _form => widget.form;

  @override
  GlassAlertStyle? get _style => widget.style;

  @override
  ValueChanged<GlassAlertAction> get _onChosen => widget.onChosen;

  // Whether the alert it stands in has text fields, the first of which
  // takes the focus, as in GlassAlert.
  bool _fieldsFirst = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fieldsFirst = _AlertFieldsScope.of(context);
  }

  @override
  bool get _autofocus => !_fieldsFirst;

  @override
  void dispose() {
    _layouts.dispose();
    super.dispose();
  }

  InputZoneFrame? _frameOf(int index) {
    final block = _block.currentContext?.findRenderObject();
    if (block is! RenderBox || !block.hasSize || index >= _shown.length) {
      return null;
    }
    return InputZoneFrame(
      _slot(index, block.size.width),
      borderRadius: _buttonRadius,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final metrics = _metrics;
      final width = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : metrics.width - 2 * metrics.buttonInset;
      _layOutActions(width);
      return _text.apply(
        _zonesAround(
          MotionMeasure(
            onSize: (t, size) => _layouts.value++,
            child: SizedBox(width: width, child: _buttons()),
          ),
          frameOf: _frameOf,
          frames: _layouts,
        ),
      );
    },
  );
}

class const _AlertFieldLook({
  required final GlassTextFieldDetails details,
  required final String? placeholder,
  required final bool first,
  required final bool last,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const role = GlassTextRole.body;
    final scale = GlassTextScale.of(
      context,
      max: _AlertLook.maxTextScale,
      role: role,
    );
    final text = scale.resolve(
      GlassTheme.textStyleOf(
        context,
        role,
      ).merge(TextStyle(color: GlassTheme.colorsOf(context).label)),
    );
    const radius = Radius.circular(GlassTextFieldBorderStyle.filledRadius);
    final placeholder = this.placeholder;
    final field = DecoratedBox(
      decoration: BoxDecoration(
        color: GlassDynamicColor.resolve(
          GlassColors.tertiarySystemFill,
          context,
        ),
        borderRadius: BorderRadius.vertical(
          top: first ? radius : Radius.zero,
          bottom: last ? radius : Radius.zero,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: GlassTextFieldBorderStyle.filled.height,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: GlassTextFieldBorderStyle.filled.textInset,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Stack(
              children: [
                if (placeholder != null)
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: ListenableBuilder(
                        listenable: details.controller,
                        builder: (context, _) => Visibility(
                          visible: details.controller.text.isEmpty,
                          child: Text(
                            placeholder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textScaler: scale.scaler,
                            style: text.copyWith(
                              color: GlassTheme.colorsOf(context).tertiaryLabel,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                details.text(
                  style: text,
                  cursorColor: GlassTheme.caretColorOf(context),
                  scale: scale,
                  loupeBuilder: GlassTextLoupe.builder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (last) return field;
    return CustomPaint(
      foregroundPainter: _FieldSeparator(
        color: GlassDynamicColor.resolve(_AlertLook.fieldSeparator, context),
        direction: Directionality.of(context),
      ),
      child: field,
    );
  }
}

class const _FieldSeparator({
  required final Color color,
  required final TextDirection direction,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final inset = GlassTextFieldBorderStyle.filled.textInset;
    canvas.drawRect(
      Rect.fromLTRB(inset, size.height - 1, size.width - inset, size.height),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_FieldSeparator oldDelegate) =>
      color != oldDelegate.color || direction != oldDelegate.direction;
}

/// The shade at the bottom of an alert whose content scrolls: black from 0 to
/// 0.045 over its last 2 points, faded in over the last 6 points of scroll
/// left, gone with none left (iOS 27.2 simulator).
class _ScrollEdge(final ScrollController scroll) extends CustomPainter {
  this : super(repaint: scroll);

  @override
  void paint(Canvas canvas, Size size) {
    if (!scroll.hasClients) return;
    final position = scroll.position;
    if (!position.hasContentDimensions) return;
    final left = position.maxScrollExtent - position.pixels;
    final shown = (left / _AlertLook.scrollEdgeFade).clamp(0.0, 1.0);
    if (shown <= 0) return;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0x00000000),
            Color.fromRGBO(0, 0, 0, _AlertLook.scrollEdgeOpacity * shown),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_ScrollEdge oldDelegate) => oldDelegate.scroll != scroll;
}
