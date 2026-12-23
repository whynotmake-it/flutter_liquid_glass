import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/raw/list_row.dart';
import 'package:apple_liquid_glass/src/raw/source.dart' show elementBelow;
import 'package:apple_liquid_glass/src/raw/zone_states_mirror.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart'
    show GlassZoomSource;
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_look.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_semantics.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_content.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_cards.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_highlight.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_hover.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_keys.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_scope.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_layer_scroll.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_rows.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_style.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_zone_ids.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion_laws.dart' show MenuSource;

part 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_context.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_inputs.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_layer.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor_widget.dart';

/// Opens and closes the menu of a [GlassMenuAnchor] or a
/// [GlassContextMenu] from code.
///
/// A controller follows the newest menu that takes it, and a menu lets it go
/// only if it still holds it, as Flutter's `MenuController` does.
///
/// Flutter: `MenuController`.
///
/// See also:
///
///  * [GlassMenuAnchor] and [GlassContextMenu], which it opens.
class GlassMenuController() {
  /// Creates a controller no menu has taken yet.
  this;

  _MenuHost<StatefulWidget>? _host;

  /// Whether the menu shows or is on its way to showing.
  bool get isOpen => _host?._isOpen ?? false;

  /// Opens the menu.
  void open() => _host?._openFromCode();

  /// Closes the menu.
  void close() => _host?._close();
}

/// The state of a widget whose menu shows on the overlay: the motion, the
/// commands and events, the touches of the open menu.
abstract class _MenuHost<W extends StatefulWidget>() extends State<W> {
  final _portal = PresentationPortalController();
  late final _content = MenuContent(onChanged: _contentChanged);
  bool _showing = false;
  final _source = MotionSource();

  /// What the open menu holds, hidden by whatever shows it: by default the
  /// control, in its box of [_source].
  MotionSource get _heldSource => _source;

  // The node the open menu holds while no row has the focus, so Escape
  // reaches the menu's own action before the presentation's.
  final _menuFocus = FocusNode(debugLabel: 'Menu', skipTraversal: true);
  MenuMotion? _motion;
  MotionSelection<MenuMotion>? _steps;
  OverlayState? _overlay;
  late GlassMenuStyle _style;
  int? _pointer;

  // Whether the touch the menu follows came while it waited to open: its
  // release before the opening counts there.
  bool _early = false;

  // The touch on the source that a hold may open the menu under, and where
  // the finger the menu follows, or is about to, rests.
  int? _held;
  Offset _finger = Offset.zero;

  // Takes a touch made between a tap's release and the menu's opening,
  // which no region lies under yet, as UIKit's menu does.
  InputCapture? _capture;

  // Where the rest of a touch goes once the menu shows under the finger:
  // the open menu's layer, which then follows it.
  final _port = InputPort();

  // The touch handed on through the port last, and whether the layer took
  // it: until then its source still ends it, and from then on the layer
  // does, also when it goes with the finger still down.
  int? _handedOn;
  bool _adopted = false;

  // The touch the layer took fresh, and whether the finger that held the
  // menu open still rests where it held, which holds the rows back until
  // its touch is over.
  int? _layerPointer;
  bool _heldInPlace = false;

  // The release of a touch on the source, until the source's own control,
  // which decides whether it was a tap, has heard it in the same event.
  double? _tapAt;

  bool _delivering = false;

  // The room the menu was laid out in, and whether it closes because that
  // room changed: it then follows the source while it closes, and takes no
  // touch and no opening until it has gone, as it could not lay out again.
  _MenuRoom? _room;
  bool _roomLeft = false;

  // The change under the open menu that the next frame answers.
  _MenuChange? _change;
  VoidCallback? _cancelChange;

  // Only read while there is a motion, whose clock it is.
  double get _now => _motion!.clock.now;

  bool get _isOpen => _motion?.isOpen ?? false;

  List<GlassMenuEntry> get _entries;
  GlassMenuOrder get _order;
  GlassMenuSelection? get _selection => null;
  GlassMenuController? get _controller;
  bool get _enabled;
  String? get _semanticLabel;

  /// A picture of the source the menu draws in the button shape as it
  /// grows out of it, for a source wider than the control; null draws
  /// [_sourceContent] live.
  Widget? get _sourceLook => null;

  /// The box the menu draws live in the button shape while it hides the
  /// source, or null for none.
  RenderBox? _sourceContent() => null;

  /// Whether the menu draws the whole source, which has no glass of its
  /// own: the menu's glass then appears as the source fades.
  bool get _drawsSourceWhole => false;

  // The box the menu drew of the source last, which left the source's own
  // layer for the menu's.
  RenderBox? _mirrored;

  /// The overlay the menu shows on, while it does.
  RenderBox? get _overlayBox {
    final box = _overlay?.context.findRenderObject();
    return box is RenderBox && box.attached ? box : null;
  }

  /// The color of the source's glass at rest (see
  /// [GlassSourceDescription.tint]).
  Color? get _sourceTint => null;

  // The motion laid out in [overlayBox] opens under a press before its
  // presentation holds it, so the anchor gives it the preferences of its
  // place, as a host that holds a motion without a MotionScope does, where
  // the overlay stands and where the held source stands as it was
  // measured; the room it was laid out in is kept.
  void _laidOut(MenuMotion motion, RenderBox overlayBox) {
    motion
      ..traits = MotionTraitsOverride.of(context)
      ..origin = overlayBox.localToGlobal(Offset.zero)
      ..sourceMoved(motion.now, _heldSource.geometry);
    _room = _roomOf(overlayBox);
  }

  /// Where the menu grows out of in [overlay]'s coordinates, or null for
  /// this widget's box.
  MenuSource _sourceIn(RenderBox overlay, Rect box) => MenuSource(box);

  /// The motion of a menu opening from [source], in the overlay's
  /// coordinates.
  MenuMotion _createMotion(MenuSource source, Size bounds, EdgeInsets padding);

  /// Lays a closed motion out again for [source].
  void _relayout(
    MenuMotion motion,
    MenuSource source,
    Size bounds,
    EdgeInsets padding,
  );

  /// What the layer draws under the menu.
  List<Widget> _backdrop(_MenuLayerState layer) => const [];

  @override
  void initState() {
    super.initState();
    _controller?._host = this;
    _content
      ..entries = _entries
      ..order = _order
      ..selection = _selection;
  }

  /// Takes a new configuration of the host's widget.
  void _updated({
    required GlassMenuController? oldController,
    required bool wasEnabled,
  }) {
    if (oldController != _controller) {
      if (identical(oldController?._host, this)) {
        oldController?._host = null;
      }
      _controller?._host = this;
    }
    final changed =
        !identical(_entries, _content.entries) ||
        _order != _content.order ||
        _selection != _content.selection;
    _content
      ..entries = _entries
      ..order = _order
      ..selection = _selection;
    if (changed) _contentChanged(animate: true);
    if (wasEnabled && !_enabled) _close();
  }

  @override
  void dispose() {
    if (identical(_controller?._host, this)) {
      _controller?._host = null;
    }
    // A touch the capture holds ends with the menu, which commands nothing
    // more.
    _pointer = null;
    _capture?.dispose();
    _cancelChange?.call();
    _steps?.removeListener(_stepped);
    _content.dispose();
    _menuFocus.dispose();
    super.dispose();
  }

  void _adopt(MenuMotion motion) {
    _motion = motion;
    final steps = _steps = MotionSelect(
      motion,
    ).select((m) => m, equals: (_, _) => false);
    steps.addListener(_stepped);
  }

  void _stepped() {
    final motion = _motion;
    if (motion == null) return;
    _deliver(motion);
    if (!motion.isOpenPending) _capture?.disarm();
  }

  void _command(
    void Function(MenuMotion motion, double t) command, {
    double? at,
  }) {
    final motion = _motion;
    if (motion == null) return;
    final t = at ?? _now;
    motion.advance(t);
    _deliver(motion);
    command(motion, t);
    _deliver(motion);
  }

  // Events a callback raises while others are delivered follow them, in
  // order, instead of interrupting them.
  void _deliver(MenuMotion motion) {
    if (motion.isOpen) _show();
    if (_delivering) return;
    _delivering = true;
    try {
      for (
        var events = motion.drainEvents();
        events.isNotEmpty;
        events = motion.drainEvents()
      ) {
        for (final event in events) {
          _receive(event);
        }
      }
    } finally {
      _delivering = false;
    }
  }

  void _receive(MenuEvent event) {
    switch (event) {
      case MenuHighlightChanged(:final from, :final to):
        _content.highlight(from, to);
      case MenuActivated(:final target):
        if (_motion?.isAboutToClose ?? false) _portal.releaseBack();
        _content.activate(target);
    }
  }

  void _contentChanged({required bool animate}) {
    final motion = _motion;
    if (motion == null || !(motion.isPresented || motion.isArming)) return;
    final animated = animate && motion.isPresented;
    _command((motion, t) => motion.updateLayout(t, animate: animated));
  }

  /// The motion, laid out for the source where it is now and advanced to
  /// [at] (now when null) if it is new.
  MenuMotion _prepare({double? at}) {
    final current = _motion;
    if (current != null && current.isPresented) {
      if (current.isClosing) {
        _content.beginSession();
        _contentChanged(animate: true);
      }
      return current;
    }
    final overlay = _overlay = _portal.overlay;
    final overlayBox = overlay.context.findRenderObject()! as RenderBox;
    final source = _sourceNow(overlayBox);
    final padding = _paddingFor(overlayBox, source);
    _content.rtl = context.isRightToLeft;
    _content.loadingLabel = GlassLocalizations.of(context).loadingLabel;
    final measured = _measured(overlayBox.size.width - padding.horizontal);
    _content
      ..texts = measured.texts
      ..metrics = measured.metrics;
    _content.beginSession();
    final MenuMotion motion;
    if (current != null) {
      _relayout(current, source, overlayBox.size, padding);
      _laidOut(current, overlayBox);
      motion = current;
    } else {
      motion = _createMotion(source, overlayBox.size, padding);
      _laidOut(motion, overlayBox);
      motion.submenuLayout = _content.submenu;
      motion.advance(at ?? motion.clock.now);
      _adopt(motion);
      setState(() {});
    }
    return motion;
  }

  /// What the rows are measured in, as the text size and Bold Text stand
  /// where the source is, in a room [availableWidth] wide.
  ({({MenuText title, MenuText subtitle}) texts, GlassMenuMetrics metrics})
  _measured(double availableWidth) {
    final textScale = GlassTextScale.of(context, role: MenuLook.titleRole);
    return (
      texts: (
        title: (style: _style.textStyle!, scale: textScale),
        subtitle: (
          style: GlassTheme.textStyleOf(context, MenuLook.subtitleRole),
          scale: GlassTextScale.of(context, role: MenuLook.subtitleRole),
        ),
      ),
      metrics: _style.metrics!.scaled(
        titleSize: textScale.scaler.scale(_style.textStyle!.fontSize!),
        availableWidth: availableWidth,
      ),
    );
  }

  /// The room of [overlayBox]: its size and the safe area of the overlay's
  /// `MediaQuery`, read without a dependency. The view's padding, not the
  /// padding, which the keyboard takes from as it rises.
  _MenuRoom _roomOf(RenderBox overlayBox) => (
    size: overlayBox.size,
    safeArea:
        _overlay?.context
            .getInheritedWidgetOfExactType<MediaQuery>()
            ?.data
            .viewPadding ??
        EdgeInsets.zero,
  );

  /// The one switch for what changes under the open menu, answered in the
  /// next frame, once the source has its new layout: a change of the room
  /// it was laid out in closes it, landing on the source where it stands
  /// then, as Flutter's `RawMenuAnchor` closes when the view changes size;
  /// a change of the text size or Bold Text lays it out again on its
  /// resize springs. The keyboard is neither: the menu takes the focus from
  /// a field it was opened from, whose keyboard then leaves.
  void _onEnvironmentChanged(_MenuChange change) {
    if (!_hearsChanges) return;
    if (_change != _MenuChange.room) _change = change;
    final clock = _motion!.clock;
    _cancelChange ??= clock.schedule(clock.now, (_) {
      final change = _change;
      _change = null;
      _cancelChange = null;
      if (!mounted) return;
      switch (change) {
        case _MenuChange.room:
          _leaveRoom();
        case _MenuChange.text:
          _measureAgain();
        case null:
      }
    });
  }

  // Whether a change under the menu is answered: it shows, and has not
  // left its room.
  bool get _hearsChanges {
    final motion = _motion;
    return motion != null && motion.isPresented && !_roomLeft;
  }

  void _leaveRoom() {
    final motion = _motion;
    if (motion == null || !motion.isPresented) return;
    _roomLeft = true;
    if (motion.isOpen) _close();
  }

  // The motion keeps the width it opened with while it shows, so text that
  // widens the menu to its room changes the room it was laid out in.
  void _measureAgain() {
    final motion = _motion;
    final overlayBox = _overlayBox;
    if (motion == null || overlayBox == null || !motion.isOpen) return;
    final padding = _paddingFor(overlayBox, motion.source);
    final measured = _measured(overlayBox.size.width - padding.horizontal);
    if (measured.metrics.width != motion.menuWidth) {
      _leaveRoom();
      return;
    }
    _content
      ..texts = measured.texts
      ..metrics = measured.metrics;
    _contentChanged(animate: true);
  }

  // Showing is a change of structure: the source says it is expanded.
  void _shown(bool showing) {
    if (showing == _showing) return;
    _showing = showing;
    if (mounted) setState(() {});
    _reportShowing(showing);
  }

  /// Whether a tap at [at], in the menu layer's box, falls on a preview
  /// the app commits from; a tap off the rows elsewhere closes the menu.
  bool _pressesPreview(Offset at) => false;

  /// A tap fell on the preview at time [t].
  void _pressPreview(double t) {}

  /// Whether the menu's layer shows: a preview the app committed takes
  /// the menu, its dim and its preview off the screen at once, while the
  /// menu closes unseen.
  ValueListenable<bool> get _layerShown => const _Shown();

  /// Tells the app the menu now shows or no longer does.
  void _reportShowing(bool showing) {}

  void _show() {
    if (!mounted) return;
    _portal.present();
    _shown(true);
  }

  void _openFromCode() {
    if (!mounted || !_enabled || _isOpen || _roomLeft) return;
    final motion = _motion;
    // A second tap while a tap's opening is pending is the menu's early
    // touch (it may choose a row as the menu shows), not another opening.
    if (motion?.isOpenPending ?? false) return;
    // The action of a tap on the source opens the menu after UIKit's tap
    // delay, as a source whose tap is the menu's does, whether the source's
    // control hears the release before the menu or after it.
    if (motion != null && !motion.isPresented) {
      final tap = _tapAt ?? (_pointer != null ? _now : null);
      if (tap != null) {
        motion.openAfterTap(tap);
        _deliver(motion);
        if (_pointer == null && motion.isOpenPending) _arm();
        return;
      }
    }
    _prepare();
    _command((motion, t) => motion.open(t));
  }

  void _close() {
    final motion = _motion;
    if (motion == null) return;
    _command((motion, t) => motion.close(t), at: math.max(_now, motion.now));
  }

  Offset _local(Offset global) {
    final box = _overlay?.context.findRenderObject();
    return box is RenderBox ? box.globalToLocal(global) : global;
  }

  /// A finger touched the menu at [global] at time [t]; whether the menu
  /// takes the touch.
  bool _pointerDown(int pointer, double t, Offset global) {
    final motion = _motion;
    if (motion == null || _pointer != null || _roomLeft) return false;
    _pointer = pointer;
    _early = motion.isOpenPending;
    _finger = global;
    final local = _local(global);
    _command((motion, t) => motion.pointerDown(t, local), at: t);
    return true;
  }

  void _openByHold(int pointer, double t) {
    final motion = _motion;
    if (motion == null || _roomLeft) return;
    _pointer = pointer;
    final local = _local(_finger);
    _command(
      (motion, t) => motion.holdOpen(t, local),
      at: math.max(t, motion.now),
    );
    _showsUnder(pointer);
  }

  /// Whether the menu shows under the finger of [pointer], which then
  /// hands the rest of its touch on to the layer.
  bool _showsUnder(int pointer) {
    if (pointer != _pointer || !_isOpen) return false;
    _handedOn = pointer;
    _adopted = false;
    _heldInPlace = _motion!.holdsInPlace;
    return true;
  }

  void _layerDown(int pointer, double t, Offset global) {
    if (pointer == _handedOn) {
      _adopted = pointer == _pointer;
    } else if (_pointerDown(pointer, t, global)) {
      _layerPointer = pointer;
    }
  }

  /// Whether the rows take the touch they are under now: not while the
  /// menu follows a finger the layer does not hear, such as one resting
  /// from before the menu showed, nor while the finger that held the menu
  /// open rests where it held.
  bool get _rowsTake {
    final pointer = _pointer;
    return !_heldInPlace &&
        (pointer == null || pointer == _layerPointer || pointer == _handedOn);
  }

  // The rows hear a release after the menu does, and a finger lifted where
  // it held chooses none.
  void _touchEnded() {
    if (_heldInPlace) scheduleMicrotask(() => _heldInPlace = false);
  }

  // A source stops feeding a touch it handed on; it still ends one no layer
  // took.
  void _sourceMove(int pointer, double t, Offset global) {
    if (pointer != _handedOn) _pointerMove(pointer, t, global);
  }

  void _sourceUp(int pointer, double t, Offset global) {
    if (pointer != _handedOn || !_adopted) _pointerUp(pointer, t, global);
  }

  void _sourceCancel(int pointer, double t) {
    if (pointer != _handedOn || !_adopted) _pointerCancel(pointer, t);
  }

  MenuSource _sourceNow(RenderBox overlayBox) {
    final box = context.findRenderObject()! as RenderBox;
    return _sourceIn(
      overlayBox,
      box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size,
    );
  }

  // A touch on the source before the menu shows is judged on the source as
  // it is now, as UIKit tests a control's current bounds; a menu that shows
  // follows what shows the source through its presentation, as a sheet
  // does ([MenuMotion.sourceMoved]).
  void _followSource() {
    final motion = _motion;
    final overlayBox = _overlayBox;
    if (motion == null ||
        overlayBox == null ||
        !mounted ||
        motion.isPresented) {
      return;
    }
    final source = _sourceNow(overlayBox);
    final current = motion.source;
    if (source.body == current.body &&
        source.shape == current.shape &&
        source.radius == current.radius) {
      return;
    }
    _relayout(
      motion,
      source,
      overlayBox.size,
      _paddingFor(overlayBox, source),
    );
    _laidOut(motion, overlayBox);
  }

  bool _roomChanged(RenderBox overlayBox) {
    final room = _room;
    return room != null && _roomOf(overlayBox) != room;
  }

  // Asked at its turn in each round of a frame's resolve phase while the
  // menu shows: whether the room it was laid out in changed, which can
  // happen without laying the menu out.
  bool _wantsResolve() {
    final overlayBox = _overlayBox;
    return overlayBox != null &&
        mounted &&
        _hearsChanges &&
        _roomChanged(overlayBox);
  }

  // In the frame's resolve phase while the menu shows, after layout.
  void _resolve() {
    final overlayBox = _overlayBox;
    if (overlayBox != null && _roomChanged(overlayBox)) {
      _onEnvironmentChanged(_MenuChange.room);
    }
  }

  // A view split by a hinge keeps the menu on the source's part. The insets
  // are the overlay's, not those of the column the source may stand in.
  EdgeInsets _paddingFor(RenderBox overlayBox, MenuSource source) =>
      GlassInsets.overlayPaddingOf(
        _overlay?.context ?? context,
        anchorPoint: overlayBox.localToGlobal(source.shape.center),
      );

  void _pointerMove(int pointer, double t, Offset global) {
    if (pointer != _pointer) return;
    _finger = global;
    _followSource();
    final local = _local(global);
    _command((motion, t) => motion.pointerMove(t, local), at: t);
    if (_heldInPlace) _heldInPlace = _motion!.holdsInPlace;
  }

  void _pointerUp(int pointer, double t, Offset global) {
    if (pointer == _held) _held = null;
    if (pointer != _pointer) return;
    _pointer = null;
    _touchEnded();
    final motion = _motion;
    if (motion == null) return;
    _followSource();
    final local = _local(global);
    final early = _early;
    _command((motion, t) {
      motion.pointerUp(t);
      if (early) motion.releaseBeforeOpen(t, local);
    }, at: t);
    if (motion.isOpenPending) _arm();
  }

  void _pointerCancel(int pointer, double t) {
    if (pointer == _held) _held = null;
    if (pointer != _pointer) return;
    _pointer = null;
    _touchEnded();
    _command((motion, t) => motion.pointerCancel(t), at: t);
  }

  void _arm() => (_capture ??= InputCapture(
    context: context,
    interactions: [
      _EarlyTouch(this).sequenced(_port.forward),
    ],
  )).arm();

  /// The opacity of the dim under the open menu, or null for none.
  double Function(MenuMotion motion)? get _dim => null;

  // The source's content drawn in the menu left its place in the source's
  // layer, which the source draws again now that it shows.
  void _returnMirrored() {
    final mirrored = _mirrored;
    _mirrored = null;
    final parent = mirrored?.parent;
    if (parent != null && parent.attached) parent.markNeedsPaint();
  }

  /// The menu on the root overlay over [child], the source.
  Widget _host(Widget child) => PresentationPortal(
    controller: _portal,
    presentation: Presentation<Object?, MenuMotion>(
      motion: (_) => _motion!,
      builder: (context, motion) => MotionVisibility(
        visible: _layerShown,
        child: GlassPresentationBoundary(
          level: null,
          child: _MenuLayer(host: this),
        ),
      ),
      source: _heldSource,
      dim: _dim,
      semanticsLabel:
          _semanticLabel ?? GlassLocalizations.of(context).menuLabel,
      barrierLabel: GlassLocalizations.of(context).menuDismissLabel,
      semanticsRole: ui.SemanticsRole.menu,
      focusNode: _menuFocus,
      onDismissed: (_) {
        _roomLeft = false;
        _change = null;
        _cancelChange?.call();
        _cancelChange = null;
        _returnMirrored();
        _shown(false);
      },
    ),
    child: child,
  );
}

/// The room an open menu is laid out in: the overlay's size and the safe
/// area of its view.
typedef _MenuRoom = ({Size size, EdgeInsets safeArea});

/// What changed under an open menu.
enum _MenuChange() {
  /// The room it was laid out in.
  room,

  /// The text size or Bold Text where its source stands.
  text,
}
