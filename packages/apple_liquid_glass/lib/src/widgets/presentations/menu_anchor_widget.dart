part of 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';

/// Builds the control a [GlassMenuAnchor] wraps, given the anchor's
/// [controller] and its `child`.
///
/// Flutter: `MenuAnchorChildBuilder`. It keeps that shape rather than this
/// package's `(context, details)`, so a builder written for `MenuAnchor`
/// moves over unchanged.
typedef GlassMenuAnchorChildBuilder = Widget Function(
  BuildContext context,
  GlassMenuController controller,
  Widget? child,
);

/// Wraps a control, such as a `GlassButton`, whose glass grows into a menu
/// of [menuChildren], as a `UIButton` with a menu does on iOS 27.
///
/// UIKit: `UIButton.menu`. SwiftUI: `Menu`. Flutter: `MenuAnchor`,
/// `CupertinoMenuAnchor`.
///
/// Pass the menu's rows, such as `GlassMenuItem`s, as [menuChildren], and
/// build the control in [builder] from the [GlassMenuController] it is
/// given: `onPressed: controller.open` opens the menu on a tap, and any
/// other action keeps the tap and leaves the menu to a hold. A [child]
/// without a [builder] gets the menu on a hold only. [enabled] false
/// turns the menu off; [controller] opens and closes it from code. The
/// anchor stands wherever the control does, under an `Overlay` such as
/// any `WidgetsApp` gives; the menu needs no route.
///
/// ```dart
/// GlassMenuAnchor(
///   menuChildren: [
///     GlassMenuItem(
///       title: 'Rename',
///       icon: const Icon(CupertinoIcons.pencil),
///       onPressed: () => debugPrint('rename'),
///     ),
///     GlassMenuItem(
///       title: 'Delete',
///       destructive: true,
///       onPressed: () => debugPrint('delete'),
///     ),
///   ],
///   builder: (context, controller, child) => GlassButton(
///     onPressed: controller.open,
///     child: const Text('Edit'),
///   ),
/// )
/// ```
///
/// The menu is a `GlassSurface`: liquid glass on the liquid renderer,
/// blurred and lit glass on the fake renderer, and a translucent fill with
/// a hairline rim and a soft shadow on the flat renderer, which also draws
/// when no `GlassScope` is above.
///
/// A tap with `onPressed: controller.open` opens the menu after UIKit's
/// delay, as `showsMenuAsPrimaryAction`; a hold opens it under the finger
/// either way. The control keeps its own touches, keys, focus, states and
/// semantics; the anchor watches the same touch, presses the control by
/// the menu's press, takes the touch once a hold opens the menu, and lets
/// the finger keep sliding over the open menu to choose the row it lifts
/// from. The control reads as expanded while the menu shows and a long
/// press opens it; focus returns to the control when the menu closes. The
/// menu shows on the root overlay without a route; Escape, Back and a tap
/// outside close it, and the tap outside reaches nothing under it. With
/// the keyboard in the menu, typing a row's first letters moves the focus
/// to it, as UIKit's type select does (`allowsTypeSelect`). The
/// menu grows out of the control on UIKit's liquid morph springs, the
/// control's glass and the menu one body joined by a neck while they part.
///
/// The control leaves the screen while the menu shows, and the menu draws
/// it live in its place: what the control shows in a frame, such as a
/// title that took the chosen item, rides the morph in that frame, and the
/// close lands on the control where it stands then. A control that
/// describes its glass with a [GlassSource] (a `GlassButton` or
/// [RawGlassButton] does) hands the menu its glass: the menu's glass grows
/// out of its shape and takes its tint at both hand-offs, while its
/// [GlassSourceContent], such as the button's label, fades on it. Any
/// other control grows untinted glass out of its box as a capsule: the
/// control fades as the menu's glass appears over it, and comes back as
/// the glass goes.
///
/// An open menu closes when the window's size or safe area changes, landing
/// on the control where it stands then, as Flutter's `MenuAnchor` closes when
/// the view changes size, and lays itself out again on its resize springs when
/// the text size or Bold Text changes; a keyboard rising or falling leaves it
/// open, so a menu opened from a focused field stays open.
///
/// Under Reduce Motion nothing grows or moves: the menu fades in at its frame
/// while the control fades out where it stands, on a critically damped spring
/// of response 0.49 s, and the other way as it closes, on one of response 0.43
/// s and damping 0.96, for a button's and a bar item's menu.
///
/// Fidelity. Measured on iOS 27: the press (menu button passport, "Placement
/// and triggers"). Measured on iPhone 16 Pro frames: the morph's springs (menu
/// button passport, "Progress and shapes"). Fitted to iOS 27.2 simulator
/// frames: the fade under Reduce Motion (context menu passport, "Reduce Motion
/// and large Dynamic Type, button menu"). NEAR: under Reduce Motion the open
/// starts at once, where iOS starts it about 0.15 s after the call.
///
/// See also:
///
///  * [GlassContextMenu], a menu beside a lifted preview.
///  * `GlassPopUpButton`, a button that shows its chosen item.
///  * [GlassMenuController], which opens and closes it from code.
///  * `MenuAnchor`, Flutter's menu on a control.
class const GlassMenuAnchor({
  /// The menu's entries.
  required final List<GlassMenuEntry> menuChildren,

  /// Builds the control the menu grows out of; null shows [child].
  final GlassMenuAnchorChildBuilder? builder,

  /// What [builder] is given to place, or the control itself without a
  /// builder.
  final Widget? child,

  /// Opens and closes the menu from code; null for the anchor's own, which
  /// [builder] is given either way.
  final GlassMenuController? controller,

  /// Called when the menu starts to show.
  final VoidCallback? onOpen,

  /// Called when the menu has gone.
  final VoidCallback? onClose,

  /// Whether a hold and the controller open the menu.
  final bool enabled = true,

  /// What accessibility calls the menu; null names it after the control's
  /// [GlassSourceDescription.semanticLabel], or the menu's default name.
  final String? semanticLabel,

  /// How the rows order in a menu that opens upward.
  final GlassMenuOrder order = GlassMenuOrder.automatic,

  /// The look of the menu's rows, over the theme's.
  final GlassMenuStyle? style,

  /// What the menu grows out of, in the coordinates of the overlay it is
  /// given, when that is not the control; null, or a call that returns
  /// null, grows it out of the control. It is read where the menu lays out,
  /// before it shows ([heldSource] carries it along after that).
  ///
  /// A bar hands the menu of one of its items a [MenuCapsuleSource]: the
  /// whole capsule around the item morphs into the menu, which lands where
  /// the capsule says.
  final MenuSource? Function(RenderBox overlay)? sourceOf,

  /// A picture of what [sourceOf] grows the menu out of, which the menu's
  /// glass carries as it grows out of it, such as the glyphs of a bar's
  /// capsule; null draws the control live.
  ///
  /// Needs a [sourceOf].
  final Widget? sourceLook,

  /// What the open menu holds in place of the control, which then stays in
  /// view: whatever shows it hides it, as a bar hides the capsule of the
  /// item whose zone's source this is; null holds the control.
  ///
  /// The shown menu follows it as a sheet follows its source: what it grew
  /// out of ([sourceOf]) moves and scales as the held source does, so the
  /// menu closes into it where it stands, under a scroll or a sheet's
  /// drag.
  final MotionSource? heldSource,

  /// Whether the control scales under a finger; false when something around
  /// it already does, as a bar's capsule does.
  final bool scalesOnPress = true,

  /// The value the menu's rows stand for and what a choice reports, as a
  /// pop-up button gives its menu; null for a menu of actions.
  final GlassMenuSelection? selection,
  super.key,
}) extends StatefulWidget {
  /// Creates an anchor of [menuChildren] around what [builder] builds, or
  /// around [child] without one.
  this
    : assert(builder != null || child != null, 'Give a builder or a child.'),
      assert(
        sourceLook == null || sourceOf != null,
        'A sourceLook draws what sourceOf grows the menu out of.',
      );

  @override
  State<GlassMenuAnchor> createState() => _GlassMenuAnchorState();
}

class _GlassMenuAnchorState() extends _MenuHost<GlassMenuAnchor> {
  final _ownController = GlassMenuController();

  // The scope the control describes its glass under ([_glass]). The whole
  // control is hidden through the host's leased source.
  final _body = MotionSource(debugLabel: 'GlassMenuAnchor');

  // The control on a layer of its own, which the menu draws in its place.
  final _control = GlobalKey(debugLabel: 'GlassMenuAnchor');

  // What the control told of its glass, read when the menu prepares, and
  // the glass it told it of.
  GlassSourceDescription? _described;
  Element? _glass;

  // Whether the control has no glass of its own, so the menu draws it whole.
  bool _hasNoGlass = false;

  // What the menu draws live in the control's place, found once the menu
  // first draws it.
  Element? _drawn;
  bool _sought = false;

  @override
  List<GlassMenuEntry> get _entries => widget.menuChildren;

  @override
  GlassMenuOrder get _order => widget.order;

  @override
  GlassMenuSelection? get _selection => widget.selection;

  @override
  GlassMenuController get _controller => widget.controller ?? _ownController;

  @override
  bool get _enabled => widget.enabled;

  @override
  String? get _semanticLabel =>
      widget.semanticLabel ?? _described?.semanticLabel;

  @override
  Widget? get _sourceLook => widget.sourceLook;

  @override
  Color? get _sourceTint => _described?.tint;

  @override
  bool get _drawsSourceWhole => _hasNoGlass;

  @override
  MotionSource get _heldSource => widget.heldSource ?? _source;

  @override
  MenuMotion _prepare({double? at}) {
    if (!(_motion?.isPresented ?? false)) _describe();
    return super._prepare(at: at);
  }

  // The first GlassSource in the control, and whether no glass lies in the
  // control: read, never written, so the build stays the control's own.
  void _describe() {
    final control = _control.currentContext as Element?;
    final body = control == null
        ? null
        : elementBelow(control, (widget) => widget is GlassSource);
    _glass = body;
    _described = (body?.widget as GlassSource?)?.description;
    _hasNoGlass =
        control != null &&
        widget.sourceOf == null &&
        elementBelow(control, (widget) => widget is GlassSurface) == null;
    _drawn = null;
    _sought = false;
  }

  @override
  RenderBox? _sourceContent() {
    var box = _drawn?.renderObject;
    if (!_sought || (_drawn != null && !(box?.attached ?? false))) {
      _sought = true;
      _drawn = _findContent();
      box = _drawn?.renderObject;
    }
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  // A control without glass is drawn whole; the content of a glass control
  // rides the menu's glass, and glass drawn twice would show, so a control
  // with glass that marks no content is not drawn.
  Element? _findContent() {
    final control = _control.currentContext as Element?;
    if (control == null || widget.sourceLook != null) return null;
    if (_hasNoGlass) return control;
    final body = elementBelow(control, (widget) => widget is GlassSource);
    return body == null
        ? null
        : elementBelow(body, (widget) => widget is GlassSourceContent);
  }

  @override
  MenuSource _sourceIn(RenderBox overlay, Rect box) {
    final given = widget.sourceOf?.call(overlay);
    if (given != null) return given;
    final described = _described;
    final rect = (described == null ? null : _glassIn(box)) ?? box;
    final shape = described?.shape ?? LiquidRoundedSuperellipse.capsule;
    return MenuSource(
      rect,
      radius: shape == LiquidRoundedSuperellipse.capsule
          ? null
          : glassCornerRadii(shape, rect.size).top,
    );
  }

  // Where the control's glass is laid out, the control standing at [box]:
  // without the press the menu gives the control, which the menu draws
  // itself as it grows out of the glass.
  Rect? _glassIn(Rect box) {
    final control = _control.currentContext?.findRenderObject();
    final glass = _glass?.renderObject;
    if (control is! RenderBox ||
        glass is! RenderBox ||
        !glass.attached ||
        !glass.hasSize) {
      return null;
    }
    return MatrixUtils.transformRect(
      glass.getTransformTo(control),
      Offset.zero & glass.size,
    ).shift(box.topLeft);
  }

  @override
  void _reportShowing(bool showing) =>
      (showing ? widget.onOpen : widget.onClose)?.call();

  @override
  MenuMotion _createMotion(
    MenuSource source,
    Size bounds,
    EdgeInsets padding,
  ) => MenuMotionInternal.create(
    tuning: _style.tuning(context: false),
    source: source,
    layout: _content.root,
    bounds: bounds,
    padding: padding,
    metrics: _content.metrics,
    clock: MotionClockScope.of(context),
  );

  @override
  void _relayout(
    MenuMotion motion,
    MenuSource source,
    Size bounds,
    EdgeInsets padding,
  ) => motion.relayout(
    source: source,
    bounds: bounds,
    padding: padding,
    metrics: _content.metrics,
  );

  @override
  void didUpdateWidget(GlassMenuAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updated(
      oldController: oldWidget.controller ?? _ownController,
      wasEnabled: oldWidget.enabled,
    );
  }

  // Watches the control's touch at its stamps, however the arena decides.
  late final _watch = FollowInteraction(
    _FollowedTouch(
      onDown: _sourceDown,
      onMove: _sourceMove,
      onUp: _sourceReleased,
      onCancel: _sourceCancel,
    ),
    role: InteractionRole.observer,
  );

  // Until the hold opens the menu the control's claims do not hold the
  // touch, so its release still taps. A finger that leaves the source's
  // reach before the hold never opens the menu by holding.
  late Interaction _hold = _holdFor(_holdDuration);
  double _holdDuration = MenuMotion.holdDuration;

  Interaction _holdFor(double duration) => _SourceHold(
    this,
    duration: duration,
    allowableMovement: TravelLimit.reach,
    onStart: (t) {
      if (_held case final held?) _openByHold(held, t);
    },
  ).sequenced(_port.forward);

  // The hold takes the delay of the style it is built with; a touch held as
  // the delay changes keeps the hold it went down on.
  void _holdBy(GlassMenuStyle style) {
    final duration = style.tuning(context: false).holdDuration;
    if (duration == _holdDuration || _held != null) return;
    _holdDuration = duration;
    _hold = _holdFor(duration);
  }

  // A touch on the source while the menu waits to open after a tap is the
  // menu's early touch: its hold opens nothing, but hands it on to the menu
  // that has opened by then.
  void _sourceDown(int pointer, double t, Offset global) {
    if (!widget.enabled || _pointer != null || _isOpen) return;
    _prepare();
    _pointerDown(pointer, t, global);
    _held = pointer;
  }

  // The source's own control runs its action on its tap; an action that
  // opens the menu opens it after UIKit's tap delay from the release.
  void _sourceReleased(int pointer, double t, Offset global) {
    _tapAt = t;
    scheduleMicrotask(() => _tapAt = null);
    _sourceUp(pointer, t, global);
  }

  // Read through the steps, so the press follows the motion's frames once
  // there is one.
  Matrix4 _pressTransform() {
    final motion = _steps?.value;
    if (motion == null || !widget.scalesOnPress) return Matrix4.identity();
    final s = motion.isPresented ? 1.0 : motion.pressScale;
    return Matrix4.diagonal3Values(s, s, 1);
  }

  @override
  Widget build(BuildContext context) {
    _style = GlassMenuStyleInternal.resolve(context, widget.style);
    _holdBy(_style);
    final enabled = widget.enabled;
    final control =
        widget.builder?.call(context, _controller, widget.child) ??
        widget.child!;
    return _host(
      MenuControlSemantics(
        expanded: _showing,
        child: InputRegion(
          interactions: [_watch, _hold],
          enabled: enabled,
          reach: glassButtonReach,
          // The control leaves the screen while the presentation holds
          // the source, and the menu draws it live from its own layer. The
          // source is where the control is laid out, without the press
          // the menu gives it.
          child: MotionSourceBox(
            source: _source,
            child: MotionDriven(
              template: () => Transform(
                transform: _pressTransform(),
                alignment: Alignment.center,
              ),
              child: RepaintBoundary(
                key: _control,
                child: GlassSourceScope(source: _body, child: control),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class const _Shown() implements ValueListenable<bool> {
  @override
  bool get value => true;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
