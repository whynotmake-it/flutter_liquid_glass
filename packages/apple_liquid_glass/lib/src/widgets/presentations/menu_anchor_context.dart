part of 'menu_anchor.dart';

/// Shows a menu beside a lifted preview of [child] when it is held, as an
/// iOS 27 context menu does.
///
/// UIKit: `UIContextMenuInteraction`. SwiftUI: `contextMenu`. Flutter:
/// `CupertinoContextMenu`.
///
/// A finger resting on [child] grows it by UIKit's measured law (nothing for
/// 0.184 s, then 32 points a second to 8 points, then 20 a second to 15 points
/// along its longest side); a finger that moves drops it back, and so does one
/// that lifts before 0.42 s. From then on the hold takes the touch, so a
/// control in [child] does not run on the release, which opens the menu. Held
/// for 0.78 s, the page dims (20 percent light, 48 percent dark), the preview
/// lifts to 1.15 times its size (26 points at most), fitted into the safe area,
/// and the menu grows out of its center beside it, on one spring of response
/// 0.284 s. The finger then slides onto a row and chooses it on release; let go
/// on the preview, it leaves the menu open. While the finger moves, the menu
/// stands still and unlit, and the preview follows it a few points, across and
/// away from the menu; a new finger on the open preview pulls it the same way.
/// A tap outside, Escape and Back close the menu, which shrinks back toward the
/// preview's center and clears on the way, its glass gone before it is there.
/// [previewBuilder] draws the open preview in place of a copy of [child],
/// fading in as it lifts.
///
/// An open menu closes when the window's size or safe area changes, its
/// preview landing on [child] where it stands then, and lays itself out again
/// when the text size or Bold Text changes; a keyboard rising or falling leaves
/// it open. Its dim follows a switch between light and dark while it shows.
///
/// Under Reduce Motion the held view keeps its size and stays in place under
/// the preview, the menu still grows out of it, and the menu closes at its
/// size, fading and sliding 23.4 points toward the preview on a critically
/// damped spring of response 0.35 s.
///
/// A press of the secondary mouse button opens the menu alone at the
/// pointer, at once, as UIKit's compact appearance does on iPadOS: no
/// preview and no dim, [child] stays in place, and the menu grows out of
/// the press and stands as beside a preview of no size there, 16 points
/// below the pointer (above it where it does not fit), centered on it or,
/// near the sides, with its edge on it. Not measured on iOS.
///
/// The context menu key and Shift+F10 open the menu beside its preview from
/// the keyboard focus: on [child], a Tab stop of its own, or on a control
/// inside it (a row under the menu), which is then the one stop and keeps
/// its own Space and Enter, ring and hover.
///
/// Screen readers find the menu's items as custom actions, as UIKit's
/// `accessibilityCustomActions` give them: each enabled, shown
/// [GlassMenuItem] with an action, through sections and enabled, shown
/// submenus, runs it without opening the menu. An item in a submenu reads
/// the submenu's title first ("Sort By, Name" in English,
/// `GlassLocalizations.menuItemInSubmenuLabel`). What a [GlassMenuDeferred]
/// loads is not offered: listing it would load it before the menu opens. The
/// actions sit on the menu's node, which [child] merges into when it is not
/// a node of its own, and a `GlassListRow` under the menu carries them, and
/// the long press that opens the menu, on its own node.
///
/// Fidelity. Fitted to iOS 27 frames: the growth under the finger, the
/// preview's lift and the spring of the preview and the menu (context menu
/// passport, "Spec"). Measured on an iPhone 16 Pro: the hold and the dim
/// (context menu passport, "Spec"). Fitted to iOS 27.2 simulator frames: the
/// menu's shape, glass and rows on the way out and back, and the preview under
/// the finger (context menu passport, "The morph under the finger"); the
/// close under Reduce Motion (context menu passport, "Reduce Motion and large
/// Dynamic Type, button menu"). NEAR: under Reduce Motion the dim keeps its
/// overshoot, where iOS's rises without it on a spring not measured, and the
/// preview follows the finger as without it, not measured; the preview's way
/// back is not measured and rides the menu's close.
///
/// See also:
///
///  * [GlassMenuAnchor], a menu a control opens.
///  * `GlassListContextMenu`, a context menu of a list row.
///  * `CupertinoContextMenu`, Flutter's context menu.
class const GlassContextMenu({
  /// The menu's entries.
  required final List<GlassMenuEntry> menuChildren,

  /// What is held.
  required final Widget child,

  /// Builds the preview shown while the menu is open, or null for a copy
  /// of [child].
  final WidgetBuilder? previewBuilder,

  /// Opens and closes the menu from code.
  final GlassMenuController? controller,

  /// Called when the menu starts to show.
  final VoidCallback? onOpen,

  /// Called when the menu has gone.
  final VoidCallback? onClose,

  /// Whether a hold opens the menu.
  final bool enabled = true,

  /// What accessibility reads for the menu.
  final String? semanticLabel,

  /// How the rows order in a menu that opens above the preview: in their
  /// own order by default, as UIKit's context menus keep them.
  final GlassMenuOrder order = GlassMenuOrder.automatic,

  /// The look of the menu's rows, over the theme's.
  final GlassMenuStyle? style,

  /// Called with the open preview as a source when a tap lands on it, as
  /// UIKit calls `willPerformPreviewActionForMenuWith`; null leaves a tap
  /// there closing the menu.
  ///
  /// A `GlassPageRoute` pushed with the source grows out of the preview as
  /// UIKit commits a tapped preview into the page it opens (`.pop`): the menu
  /// and its dim go at once, the preview fills the growing page and fades out
  /// over its first 0.14 s, the page fades in and the screen behind gives way
  /// to the page's background. Popped, the page zooms back into [child].
  /// Pushing nothing closes the menu as usual (`.dismiss`).
  ///
  /// ```dart
  /// onPreviewPressed: (MotionSource preview) => Navigator.of(context).push(
  ///   GlassPageRoute(source: preview, builder: (_) => const PlantPage()),
  /// ),
  /// ```
  ///
  /// Not reproduced: UIKit draws the page twice, live in the growing preview
  /// and whole behind the fading screen; here it draws once, in the preview,
  /// over the page's background color. UIKit's "popped" haptic at the tap is
  /// not played (its kind is not measured).
  ///
  /// Measured on the iOS 27.2 simulator: the preview's commit (context menu
  /// passport, "Preview commit animation").
  final ValueChanged<MotionSource>? onPreviewPressed,

  /// Receives the states of the held view's region: hovered, focused and
  /// pressed as input sets them, and any an app sets itself, such as
  /// selected, which input leaves; null for the menu's own.
  ///
  /// A given controller is the app's to dispose.
  final WidgetStatesController? statesController,

  /// The held view's focus: a Tab stop where the context menu key opens the
  /// menu; null for the menu's own, which steps aside from traversal while
  /// [child] holds a stop of its own.
  ///
  /// A given node keeps its own `skipTraversal`, and is the app's to
  /// dispose.
  final FocusNode? focusNode,
  super.key,
}) extends StatefulWidget {
  /// Creates a context menu of [menuChildren] for [child].
  this;

  @override
  State<GlassContextMenu> createState() => _ContextMenuState();
}

/// Package-internal members of [GlassContextMenu].
@internal
extension GlassContextMenuInternal on GlassContextMenu {
  /// The scale of UIKit's open preview over a preview of natural [size]:
  /// 1.15 while that adds at most 26 points along its longest side, those
  /// points beyond (iPhone 16 Pro, iOS 27).
  static double previewScale(Size size) {
    final longest = size.longestSide;
    if (longest <= 0) return 1;
    return 1 + math.min(0.15 * longest, 26) / longest;
  }
}

class _ContextMenuState() extends _MenuHost<GlassContextMenu> {
  late final _holdGrowth = ContextHoldMotion(
    clock: MotionClockScope.of(context),
  );
  late final _growth = _holdGrowth.select((hold) => hold.growth);

  late final _rest = FollowInteraction(
    _FollowedTouch(onDown: _down, onMove: _move),
    role: InteractionRole.observer,
  );

  // The travel that drops the hold is not measured on iOS.
  late final _hold = _SourceHold(
    this,
    duration: ContextHoldMotion.openAfter,
    allowableMovement: TravelLimit.touchSlop,
    armAfter: ContextHoldMotion.commitAfter,
    onStart: (t) => _openUnder(t, _holdGrowth.release(t)),
    onCommit: _lifted,
    onFail: _drop,
  ).sequenced(_port.forward);
  _AnchorFocusNode? _ownFocus;
  WidgetStatesController? _ownStates;

  FocusNode get _focus =>
      widget.focusNode ?? (_ownFocus ??= _AnchorFocusNode());

  // What the region reports of the keyboard focus and the mouse.
  WidgetStatesController get _states =>
      widget.statesController ?? (_ownStates ??= WidgetStatesController());

  late _AnchorStates _shownStates = _AnchorStates(_states, _focus);

  late final _secondary = _SecondaryClick(onClick: _click);

  // The open preview as a page's source, and the anchor once the menu has
  // gone, so a page committed out of the preview zooms back into it.
  final _previewSource = MotionSource(debugLabel: 'GlassContextMenu.preview');
  final _idleSource = MotionSource();

  // Whether the menu's layer shows: a committed preview takes it off.
  final _layerVisible = ValueNotifier<bool>(true);

  @override
  ValueListenable<bool> get _layerShown => _layerVisible;

  @override
  bool _pressesPreview(Offset at) =>
      widget.onPreviewPressed != null &&
      _compactAt == null &&
      _previewNow().contains(at);

  @override
  void _pressPreview(double t) {
    widget.onPreviewPressed?.call(_previewSource);
    if (_previewSource.isHidden) _layerVisible.value = false;
    _close();
  }

  // The press of the pointer's secondary button that opens the menu now, in
  // the anchor's coordinates, read only through that opening.
  Offset? _clicked;

  // Where the menu, open or last opened, stands alone at the pointer, in the
  // anchor's coordinates; null for a menu beside its preview.
  Offset? _compactAt;

  // The dim's opacity at its full, which follows the appearance while the
  // menu shows.
  double _fullDim = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final full = GlassColors.dimmingOpacityOf(
      GlassTraits.of(context).brightness,
    );
    if (full == _fullDim) return;
    _fullDim = full;
    // A command makes the motion's selections read again, the dim's too.
    _contentChanged(animate: true);
  }

  @override
  void dispose() {
    _shownStates.dispose();
    _ownFocus?.dispose();
    _ownStates?.dispose();
    _layerVisible.dispose();
    super.dispose();
  }

  @override
  void _reportShowing(bool showing) {
    if (showing) _layerVisible.value = true;
    (showing ? widget.onOpen : widget.onClose)?.call();
  }

  // The held view where it stands: the source the menu carries along
  // ([MenuMotion.sourceMoved]).
  Rect get _heldRect => _motion?.source.shape ?? Rect.zero;
  Rect _previewRect = Rect.zero;

  // How much the hold grew the held view while the menu opens; none once
  // it closes, as the hidden view is by then.
  double _homeGrowth = 1;

  // Where the preview grows out of and lands: the held view where it
  // stands, as the hold grew it.
  Rect get _home {
    final held = _heldRect;
    return Rect.fromCenter(
      center: held.center,
      width: held.width * _homeGrowth,
      height: held.height * _homeGrowth,
    );
  }

  @override
  List<GlassMenuEntry> get _entries => widget.menuChildren;

  @override
  GlassMenuOrder get _order => widget.order == GlassMenuOrder.automatic
      ? GlassMenuOrder.fixed
      : widget.order;

  @override
  GlassMenuController? get _controller => widget.controller;

  @override
  bool get _enabled => widget.enabled;

  @override
  String? get _semanticLabel => widget.semanticLabel;

  @override
  void didUpdateWidget(GlassContextMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updated(
      oldController: oldWidget.controller,
      wasEnabled: oldWidget.enabled,
    );
    if (oldWidget.statesController != widget.statesController ||
        oldWidget.focusNode != widget.focusNode) {
      _shownStates.dispose();
      _shownStates = _AnchorStates(_states, _focus);
    }
  }

  void _click(double t, Offset position) {
    _clicked = _secondary.byPointer ? position : null;
    _openFromCode();
    _clicked = null;
  }

  @override
  MenuMotion _prepare({double? at}) {
    if (!(_motion?.isPresented ?? false) && _clicked != _compactAt) {
      setState(() => _compactAt = _clicked);
    }
    return super._prepare(at: at);
  }

  // At the pointer the held view is the press, a preview of no size.
  @override
  MenuSource _sourceIn(RenderBox overlay, Rect box) {
    final at = _compactAt;
    return MenuSource(
      at == null
          ? box
          : Rect.fromCenter(center: box.topLeft + at, width: 0, height: 0),
    );
  }

  MenuAttachment _attach(Rect held, Size bounds, EdgeInsets padding) {
    final preferred =
        held.size * GlassContextMenuInternal.previewScale(held.size);
    final fitted = MenuAttachment.fitPreview(
      preferred: preferred,
      bounds: bounds,
      padding: padding,
    );
    return MenuAttachment(
      held: held,
      preview: Rect.fromCenter(
        center: held.center,
        width: fitted.width,
        height: fitted.height,
      ),
    );
  }

  @override
  MenuMotion _createMotion(
    MenuSource source,
    Size bounds,
    EdgeInsets padding,
  ) {
    final attachment = _attach(source.shape, bounds, padding);
    final motion = MenuMotionInternal.create(
      tuning: _style.tuning(context: true),
      source: source,
      layout: _content.root,
      bounds: bounds,
      padding: padding,
      metrics: _content.metrics,
      attachment: attachment,
      clock: MotionClockScope.of(context),
    );
    _placePreview(motion);
    return motion;
  }

  @override
  void _relayout(
    MenuMotion motion,
    MenuSource source,
    Size bounds,
    EdgeInsets padding,
  ) {
    motion.relayout(
      source: source,
      bounds: bounds,
      padding: padding,
      metrics: _content.metrics,
      attachment: _attach(source.shape, bounds, padding),
    );
    _placePreview(motion);
  }

  void _placePreview(MenuMotion motion) {
    _homeGrowth = 1;
    _previewRect = motion.attachment!.preview.shift(motion.previewShift);
  }

  @override
  void _stepped() {
    super._stepped();
    if (_motion?.isClosing ?? false) _homeGrowth = 1;
  }

  void _openUnder(double t, double growth) {
    final pointer = _held;
    if (pointer == null || !mounted || !_enabled || _isOpen) return;
    _prepare(at: t);
    final longest = _heldRect.size.longestSide;
    _homeGrowth = longest <= 0 ? 1.0 : 1 + growth / longest;
    _openByHold(pointer, t);
  }

  // The finger lifted after the hold opened the menu.
  void _lifted(double t) {
    final pointer = _held;
    _held = null;
    if (pointer != null) _sourceUp(pointer, t, _finger);
  }

  void _drop(double t) {
    _held = null;
    _holdGrowth.release(t);
  }

  void _down(int pointer, double t, Offset global) {
    if (!_enabled ||
        _held != null ||
        _pointer != null ||
        (_motion?.isPresented ?? false)) {
      return;
    }
    _held = pointer;
    _finger = global;
    _holdGrowth.down(t);
  }

  void _move(int pointer, double t, Offset global) {
    if (pointer == _held) _finger = global;
  }

  Matrix4 _growthTransform() {
    final size = _heldRect.isEmpty
        ? (context.findRenderObject() as RenderBox?)?.size ?? Size.zero
        : _heldRect.size;
    final longest = size.longestSide;
    final s = longest <= 0 ? 1.0 : 1 + _holdGrowth.growth / longest;
    return Matrix4.diagonal3Values(s, s, 1);
  }

  Rect _previewNow() {
    final motion = _motion;
    if (motion == null) return _home;
    return Rect.lerp(
      _home,
      _previewRect,
      motion.progress,
    )!.shift(motion.previewPull);
  }

  @override
  double Function(MenuMotion motion) get _dim =>
      (motion) =>
          _compactAt == null && _layerVisible.value ? _fullDim * motion.dim : 0;

  // The preview a page commits out of, while the app takes taps on it.
  Widget _committable(Widget preview) => widget.onPreviewPressed == null
      ? preview
      : GlassZoomSource(source: _previewSource, preview: true, child: preview);

  @override
  List<Widget> _backdrop(_MenuLayerState layer) {
    if (_compactAt != null) return const [];
    final natural = _heldRect.size;
    final builder = widget.previewBuilder;
    final frames = layer.frames;
    Widget carried(Size size, Widget child) => menuDriven(frames, (_) {
      final rect = _previewNow();
      return menuPlacement(
        rect.topLeft & size,
        Transform(
          alignment: Alignment.topLeft,
          transform: Matrix4.diagonal3Values(
            size.width <= 0 ? 1 : rect.width / size.width,
            size.height <= 0 ? 1 : rect.height / size.height,
            1,
          ),
        ),
      );
    }, child: child);
    double shown() => ((_motion?.progress ?? 0) * 2).clamp(0.0, 1.0);
    // The preview is a picture of the anchor, which screen readers read
    // in its place.
    return [
      IgnorePointer(
        child: ExcludeSemantics(
          child: Stack(
            children: [
              carried(
                natural,
                builder == null
                    ? _committable(widget.child)
                    : menuDriven(
                        frames,
                        (_) => Opacity(opacity: 1 - shown()),
                        child: widget.child,
                      ),
              ),
              if (builder != null)
                carried(
                  _previewRect.size,
                  menuDriven(
                    frames,
                    (_) => Opacity(opacity: shown()),
                    child: _committable(Builder(builder: builder)),
                  ),
                ),
            ],
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    _style = GlassMenuStyleInternal.resolve(context, widget.style);
    final enabled = widget.enabled;
    final actions = enabled
        ? menuActions(
            _entries,
            localizations: GlassLocalizations.of(context),
            selection: _selection,
          )
        : null;
    // The anchor is the region's one node, named by what it shows, with
    // the hold as its long press; the menu is read after it.
    return _host(
      InputRegion(
        interactions: [_rest, _hold, _secondary],
        feedback: (event) =>
            event is LongPressArmEvent ? MotionHaptic.heavyImpact : null,
        statesController: _states,
        mouseCursor: WidgetStateMouseCursor.adaptiveClickable,
        enabled: enabled,
        focusNode: _focus,
        semantics: SemanticsProperties(
          customSemanticsActions: actions,
        ),
        child: MotionSourceBox(
          source: _source,
          child: MotionScope(
            motion: _holdGrowth,
            child: menuDriven(
              _growth,
              (_) => Transform(
                alignment: Alignment.center,
                transform: _growthTransform(),
              ),
              child: GlassHighlightPaint(
                states: _shownStates,
                shape: const LiquidRoundedRectangle(radius: 0),
                wash: true,
                child: RawGlassListRowInternal.heldMenu(
                  actions: actions,
                  onLongPress: enabled ? _openFromCode : null,
                  child: widget.onPreviewPressed == null
                      ? widget.child
                      : GlassZoomSource(
                          source: _showing ? _idleSource : _previewSource,
                          preview: !_showing,
                          child: widget.child,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The focus of a context menu's anchor: a Tab stop of its own, where the
/// context menu key lands, unless what it holds has one. From a stop inside
/// it, a row under the menu, the key opens the menu all the same.
class _AnchorFocusNode() extends FocusNode {
  this : super(debugLabel: 'GlassContextMenu');

  @override
  bool get skipTraversal => super.skipTraversal || _holdsStop(this);
}

/// Whether a Tab stop lies inside [node].
bool _holdsStop(FocusNode node) =>
    node.descendants.any((node) => node.canRequestFocus && !node.skipTraversal);

/// What the ring and the hover wash around a context menu's anchor follow:
/// its region's states, focused only while the anchor itself has the focus,
/// and not hovered while it holds a Tab stop, whose control answers the
/// pointer itself.
class _AnchorStates(
  final ValueListenable<Set<WidgetState>> _states,
  final FocusNode _focus,
) extends ChangeNotifier implements ValueListenable<Set<WidgetState>> {
  this {
    _states.addListener(notifyListeners);
    _focus.addListener(notifyListeners);
  }

  @override
  Set<WidgetState> get value {
    final focused = _focus.hasPrimaryFocus;
    final hovered = !_holdsStop(_focus);
    return {
      for (final state in _states.value)
        if ((state != WidgetState.focused || focused) &&
            (state != WidgetState.hovered || hovered))
          state,
    };
  }

  @override
  void dispose() {
    _states.removeListener(notifyListeners);
    _focus.removeListener(notifyListeners);
    super.dispose();
  }
}

/// A secondary click that tells a press of the pointer's button from a key.
final class _SecondaryClick({super.onClick}) extends SecondaryClickInteraction {
  /// Whether the click reported last was a press of the pointer's button.
  bool byPointer = false;

  @override
  InteractionUpdate handle(InteractionInput input) {
    if (input is PointerDownInput || input is ContextMenuInput) {
      byPointer = input is PointerDownInput;
    }
    return super.handle(input);
  }
}
