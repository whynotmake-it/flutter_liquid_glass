import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart'
    show SheetMotionLiquid;
import 'package:apple_liquid_glass/src/raw/keyboard_guide.dart';
import 'package:apple_liquid_glass/src/raw/scroll_handoff.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassSheetDetent, GlassStackHost;
export 'package:apple_liquid_glass/motion_laws.dart'
    show
        EdgeAttachedSheetStance,
        FloatingSheetStance,
        FormSheetStance,
        FullScreenSheetStance,
        SheetMotion,
        SheetStance;

part 'package:apple_liquid_glass/src/raw/sheet_detents.dart';
part 'package:apple_liquid_glass/src/raw/sheet_placement.dart';
part 'package:apple_liquid_glass/src/raw/sheet_render.dart';
part 'package:apple_liquid_glass/src/raw/sheet_scroll.dart';
part 'package:apple_liquid_glass/src/raw/sheet_view.dart';

/// Builds a [RawGlassSheet]'s background from [details]; it runs when the
/// sheet's placement or the builder changes, not as the sheet moves.
typedef RawGlassSheetBackgroundBuilder = Widget Function(
  BuildContext context,
  RawGlassSheetBackgroundDetails details,
);

/// Builds what a [RawGlassSheet]'s drag handle band draws from [details]; it
/// runs when the detent, the detents, the drag handle or the builder
/// change, not as the sheet moves.
typedef RawGlassSheetDragHandleBuilder = Widget Function(
  BuildContext context,
  RawGlassSheetDragHandleDetails details,
);

/// What a [RawGlassSheetBackgroundBuilder] builds a sheet's background from.
///
/// What the builder returns fills the sheet's body, under its content and
/// inside its clip, and moves with it. The sheet does not build it again as
/// it moves: what moves arrives as a listenable.
///
/// See also:
///
///  * [RawGlassSheet.backgroundBuilder], which gets them.
///  * `GlassSheetBackgroundDetails`, the same with the glass sheet's look.
@immutable
base class const RawGlassSheetBackgroundDetails({
  /// The outline of the glass in this frame: the top corners' radius and the
  /// bottom corners' of the moment, as the sheet rounds and squares them on
  /// its way between floating and docked.
  required final ValueListenable<GlassFrame> frame,

  /// How far the sheet has turned from glass to its docked fill: 0 while it
  /// floats on glass, 1 once it docks opaque at its largest detent, between
  /// as it grows into the dock.
  ///
  /// The sheet's content reads glass or fill by it, whatever the builder
  /// draws.
  required final ValueListenable<double> fill,

  /// Where the sheet stands in its window: hanging from the bottom edge,
  /// floating clear of the edges, as a form sheet's card, or covering the
  /// window.
  required final SheetStance stance,
}) {
  /// Describes a sheet's background.
  this;
}

/// What a [RawGlassSheetDragHandleBuilder] builds the inside of a sheet's
/// drag handle band from.
///
/// The sheet keeps the band around what the builder returns: its 44 point
/// target, its semantics and the steps through the detents.
///
/// See also:
///
///  * [RawGlassSheet.dragHandleBuilder], which gets them.
///  * `GlassSheetDragHandleDetails`, the same with the glass sheet's look.
@immutable
base class const RawGlassSheetDragHandleDetails({
  /// Whether the sheet was asked for a drag handle (`showDragHandle`).
  ///
  /// Without one the band is still there where the sheet has more than one
  /// detent, a target with nothing drawn.
  required final bool shown,

  /// The detent the sheet rests at or heads to.
  required final GlassSheetDetent detent,

  /// The sheet's detents.
  required final List<GlassSheetDetent> detents,
}) {
  /// Describes a sheet's drag handle.
  this;
}

/// The behaviour of an iOS 27 sheet, around a background, a drag handle and
/// content its builders draw: the core `showGlassSheet` builds its sheet
/// on.
///
/// UIKit: `UISheetPresentationController`. SwiftUI: `sheet` with
/// `presentationDetents`. Flutter: `DraggableScrollableSheet`.
///
/// It runs [motion]'s law and takes the sheet's input: the drag and the
/// swell under a finger, a drag on the page above an undimmed sheet that
/// picks its top up, the drags a scroll view in the content hands it at
/// its top ([GlassSheet.scrollControllerOf]), the keyboard it rises over,
/// and the steps through the detents a tap on its top band, a key or a
/// screen reader takes. It lays the sheet out in its window ([sizing],
/// [placement], the part of the window left of a fold), moves and clips it
/// by its frame, and recedes, dims and hides it under what is stacked on
/// it. It draws nothing of its own: [backgroundBuilder] fills its body,
/// [dragHandleBuilder] draws inside its band.
///
/// It closes only through its presentation: a drag that would take the
/// sheet away asks [canDismiss] first, tells [onDismiss], and the sheet
/// leaves as its presentation closes. While [dismissing] is true the sheet
/// takes no new touch, drag or step.
///
/// [detents], [initialDetent], [largestUndimmedDetent], [controller],
/// [restorationId], [stackedOn] and [stackHost] are read once, when the
/// sheet is built first: the sheet takes new detents through
/// [GlassSheet.setDetents]. The other parameters are read as they change.
///
/// See also:
///
///  * `showGlassSheet`, the glass sheet on it.
///  * [GlassSheet], what its content can do with it.
///  * [SheetMotion], the law it runs.
class const RawGlassSheet({
  /// The law the sheet moves on, which its presentation runs.
  required final SheetMotion motion,

  /// Builds the content.
  required final WidgetBuilder builder,

  /// Whether a drag may take the sheet away now; asked as each drag
  /// starts.
  required final bool Function() canDismiss,

  /// Asks the presentation to close: a drag or a fling took the sheet past
  /// its smallest detent, or tried to where [canDismiss] said no.
  ///
  /// It runs for such an attempt too, so the presentation can tell of it as
  /// UIKit tells its delegate; there it must refuse, as a presentation's
  /// dismiss policy does, or the presentation closes the sheet after all.
  required final VoidCallback onDismiss,

  /// Whether the presentation is closing; read at each touch and step,
  /// never listened to, so it must be true from the call that begins the
  /// dismissal on, as `PresentationHandle.isDismissing` is.
  required final ValueListenable<bool> dismissing,

  /// The heights the sheet rests at.
  final List<GlassSheetDetent> detents = const [GlassSheetDetent.large],

  /// The detent the sheet comes in at; null for the first of [detents].
  final GlassSheetDetent? initialDetent,

  /// The largest detent that leaves the page undimmed and touchable; null
  /// dims at every detent.
  final GlassSheetDetent? largestUndimmedDetent,

  /// Whether the band at the top shows a drag handle.
  final bool showDragHandle = false,

  /// Whether a drag up on a scroll view in the content expands the sheet
  /// before the content scrolls.
  final bool scrollingExpandsSheet = true,

  /// Called with the detent the user picks: by a drag, a tap on the band, a
  /// key or a screen reader, not by code.
  final ValueChanged<GlassSheetDetent>? onDetentChanged,

  /// Reads and moves the sheet from outside.
  final GlassSheetController? controller,

  /// Restores the detent the sheet rested at under this id.
  final String? restorationId,

  /// How the sheet sizes in a tablet's regular window.
  final GlassSheetSizing sizing = GlassSheetSizing.page,

  /// Where a form sheet with detents stands in a tablet's regular window.
  final GlassSheetPlacement placement = GlassSheetPlacement.automatic,

  /// The radius of the sheet's corners, or null for UIKit's: 38 at the top,
  /// 32 for a sheet clear of the window's edges.
  final double? cornerRadius,

  /// The card of a form sheet ([GlassSheetSizing.form]) in a tablet's
  /// regular window; null for the measured card.
  final Size? formSize,

  /// Builds the sheet's background; null draws none.
  final RawGlassSheetBackgroundBuilder? backgroundBuilder,

  /// Builds what the drag handle band draws; null draws nothing in it.
  final RawGlassSheetDragHandleBuilder? dragHandleBuilder,

  /// The presentation this sheet was shown from, which it stacks on.
  final GlassStackHost? stackedOn,

  /// The host this sheet holds for what is shown from inside it.
  final GlassSheetStackHost? stackHost,

  /// What the source the sheet zooms out of looks like, drawn over the
  /// sheet while it zooms ([SheetMotion.zoom]) as wide as the sheet from its
  /// top, crossfading into the sheet as it grows and back as it shrinks;
  /// null draws only the sheet.
  final Widget? sourceLook,

  /// What a glass source draws on its glass, drawn over the sheet's
  /// container while the sheet's glass grows out of the source's, the two
  /// fused into one body: it draws itself where the source's glass is in
  /// each frame, and fades as the sheet's content shows; null draws
  /// nothing there.
  final Widget? sourceContent,
  super.key,
}) extends StatelessWidget {
  /// Creates the behaviour of a sheet on [motion].
  this;

  @override
  Widget build(BuildContext context) =>
      GlassSheetBand(child: _SheetView(sheet: this));

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<SheetMotion>('motion', motion))
      ..add(ObjectFlagProperty<bool Function()>.has('canDismiss', canDismiss))
      ..add(ObjectFlagProperty<VoidCallback>.has('onDismiss', onDismiss))
      ..add(
        DiagnosticsProperty<ValueListenable<bool>>('dismissing', dismissing),
      )
      ..add(IterableProperty<GlassSheetDetent>('detents', detents))
      ..add(
        DiagnosticsProperty<GlassSheetDetent>(
          'initialDetent',
          initialDetent,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassSheetDetent>(
          'largestUndimmedDetent',
          largestUndimmedDetent,
          defaultValue: null,
        ),
      )
      ..add(
        FlagProperty(
          'showDragHandle',
          value: showDragHandle,
          ifTrue: 'showDragHandle',
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'scrollingExpandsSheet',
          scrollingExpandsSheet,
          defaultValue: true,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<GlassSheetDetent>>.has(
          'onDetentChanged',
          onDetentChanged,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassSheetController>(
          'controller',
          controller,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('restorationId', restorationId, defaultValue: null))
      ..add(
        EnumProperty<GlassSheetSizing>(
          'sizing',
          sizing,
          defaultValue: GlassSheetSizing.page,
        ),
      )
      ..add(
        EnumProperty<GlassSheetPlacement>(
          'placement',
          placement,
          defaultValue: GlassSheetPlacement.automatic,
        ),
      )
      ..add(DoubleProperty('cornerRadius', cornerRadius, defaultValue: null))
      ..add(DiagnosticsProperty<Size>('formSize', formSize, defaultValue: null))
      ..add(
        ObjectFlagProperty<RawGlassSheetBackgroundBuilder>.has(
          'backgroundBuilder',
          backgroundBuilder,
        ),
      )
      ..add(
        ObjectFlagProperty<RawGlassSheetDragHandleBuilder>.has(
          'dragHandleBuilder',
          dragHandleBuilder,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassStackHost>(
          'stackedOn',
          stackedOn,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassSheetStackHost>(
          'stackHost',
          stackHost,
          defaultValue: null,
        ),
      );
  }
}

/// The stack a [RawGlassSheet] holds for what is shown from inside it.
///
/// Give one to the sheet as `stackHost` and to the
/// `GlassPresentationBoundary` around it: a sheet or another presentation
/// shown from the sheet's content stacks on it, and the sheet recedes, dims
/// and hides under it as UIKit's sheets do. A form sheet's card takes
/// nothing on it.
///
/// It answers for the sheet built with it last, and for none once that
/// sheet is gone; it holds nothing to dispose.
final class GlassSheetStackHost() implements GlassStackHost {
  /// Creates a host no sheet holds yet.
  this;

  _SheetViewState? _sheet;

  @override
  double get dock => _sheet?.widget.sheet.motion.dock ?? 0;

  @override
  void stack(GlassStackedPresence presence) => _sheet?._stack.stack(presence);

  @override
  void unstack(GlassStackedPresence presence) =>
      _sheet?._stack.unstack(presence);
}

/// The host a glass sheet shown at [context] stacks on, of [below], the
/// host where it is shown; null where it stacks on none.
///
/// A sheet shown from inside another stacks on it: the page keeps the
/// first one's dim, and the second dims the first's area instead. A form
/// sheet's card takes no part in it, as host or as guest: it stays drawn
/// under a sheet shown from it, and a page sheet stays drawn under a card
/// shown from it, the card dimming it as a first sheet; no measurement says
/// either recedes or hides as a page sheet below one does.
@internal
GlassStackHost? glassSheetStackedOn(
  BuildContext context,
  GlassStackHost? below, {
  required GlassSheetSizing sizing,
  required GlassSheetPlacement placement,
  required bool detented,
}) {
  if (below == null) return null;
  if (below is GlassSheetStackHost &&
      below._sheet?._stance is FormSheetStance) {
    return null;
  }
  final stance = _stanceAt(
    context,
    sizing: sizing,
    placement: placement,
    detented: detented,
  );
  return stance is FormSheetStance ? null : below;
}

/// What the content of the sheet around [context] sits on, from 0 on the
/// sheet's docked fill to 1 on its glass, for the material scope the glass
/// sheet puts around its content: written as the sheet lays out and moves,
/// with its background's fill.
@internal
ValueListenable<double> glassSheetGlassOf(BuildContext context) {
  final scope = context.getInheritedWidgetOfExactType<_SheetScope>();
  if (scope == null) {
    throw FlutterError('glassSheetGlassOf called outside a glass sheet.');
  }
  return scope.state._glassShare;
}

/// The drag handle's size in unscaled points: the band lays itself out around
/// it, and the glass sheet's drag handle draws it.
///
/// Measured: 60 by 4 points, its top 6 below the sheet's (sheets passport,
/// "Spec - laws").
@internal
const Size glassSheetDragHandleSize = Size(60, 4);

/// What a sheet's content can do with its sheet.
///
/// See also:
///
///  * `showGlassSheet` and [RawGlassSheet], which show one.
///  * [GlassSheetController], the same from the code that showed it.
abstract interface class GlassSheet() {
  /// The detent the sheet rests at or heads to.
  GlassSheetDetent get detent;

  /// The sheet's detents.
  List<GlassSheetDetent> get detents;

  /// The largest detent that leaves the page undimmed and touchable, null
  /// where every detent dims.
  GlassSheetDetent? get largestUndimmedDetent;

  /// Moves the sheet to [detent] on the sheet's spring.
  void animateTo(GlassSheetDetent detent);

  /// Resolves the custom detents again, as UIKit's `invalidateDetents`: for a
  /// [GlassSheetDetent.custom] whose resolver reads something that changed.
  ///
  /// The sheet moves to the new height of its detent on its spring.
  void invalidateDetents();

  /// Replaces the sheet's [detents] while it is up, as UIKit's sheet takes
  /// new detents inside `animateChanges`.
  ///
  /// The sheet keeps the detent it rests at or heads to where [detents]
  /// holds an equal one, else moves to [selected], else to the detent of
  /// [detents] nearest its height, on its own spring; a move from here is
  /// not the user's pick, so `onDetentChanged` does not hear it.
  /// [largestUndimmedDetent] replaces the sheet's on every call, null
  /// dimming at every detent: pass [GlassSheet.largestUndimmedDetent] to
  /// keep it.
  ///
  /// A restored sheet comes back with the detents its route was built
  /// with, at the detent it rested at when that is one of them.
  ///
  /// NEAR: the spring of the move is the sheet's own; the curve of UIKit's
  /// `animateChanges` is not read.
  void setDetents(
    List<GlassSheetDetent> detents, {
    GlassSheetDetent? selected,
    GlassSheetDetent? largestUndimmedDetent,
  });

  /// The sheet around [context]; [context] rebuilds when its detent
  /// changes.
  static GlassSheet of(BuildContext context) {
    final sheet = maybeOf(context);
    if (sheet == null) {
      throw FlutterError('GlassSheet.of called outside a glass sheet.');
    }
    return sheet;
  }

  /// The sheet around [context], or null outside one.
  static GlassSheet? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DetentScope>()?.state;

  /// A scroll controller for the sheet's main scrollable that hands its
  /// drags to the sheet as UIKit does; [context] does not rebuild when the
  /// detent changes.
  ///
  /// On Android and iOS a vertical scroll view in the sheet with no
  /// controller of its own takes it by itself, as Flutter's primary scroll
  /// controller; pass it on other platforms, below a navigator nested in the
  /// sheet, or to a scroll view that would otherwise make its own. In a
  /// form sheet's card it hands no drag to the card and keeps the scroll
  /// view's physics, so content that fits leaves a swipe to the card;
  /// Flutter makes a vertical scroll view with no controller of its own
  /// always scrollable, and such a view in a card takes that swipe.
  static ScrollController scrollControllerOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_SheetScope>();
    if (scope == null) {
      throw FlutterError(
        'GlassSheet.scrollControllerOf called outside a glass sheet.',
      );
    }
    return scope.state._scroll;
  }

  /// How far the sheet around [context] has become a capsule, or null
  /// outside a sheet. It makes no dependency: listen to it.
  static GlassSheetCapsule? maybeCapsuleOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SheetScope>()?.state._capsule;
}

/// How far a sheet has become a capsule, as a page in it reads it.
///
/// A detent of 100 points or less is a capsule: as the sheet heads to it,
/// a page's floating toolbar takes the sheet, as Maps' search field is its
/// collapsed card. By the [share] the page's navigation bar slides up and
/// its content down out of the capsule, by [height] times the share, and
/// its toolbar moves to stand centred in the capsule. They move rather
/// than fade: glass under a fractional opacity reads an empty pass.
/// `GlassPageScaffold` does this by itself; a page of the app's own reads
/// [GlassSheet.maybeCapsuleOf] to do the same.
///
/// It notifies its listeners in the frame's motion step, only when [share]
/// or [height] changes: a sheet with no capsule detent never notifies.
abstract interface class GlassSheetCapsule() implements Listenable {
  /// How far the sheet has become its capsule, from 0 (a sheet) to 1.
  double get share;

  /// The height of the capsule the sheet heads to, or 0 before the sheet
  /// is laid out.
  double get height;
}

/// Reads and moves a sheet from the code that showed it, as [GlassSheet.of]
/// does from inside the sheet.
///
/// UIKit: `UISheetPresentationController.selectedDetentIdentifier`.
/// SwiftUI: `presentationDetents(_:selection:)`. Flutter:
/// `DraggableScrollableController`.
///
/// Pass it to `showGlassSheet` or [RawGlassSheet] as `controller`. It is
/// attached while that sheet is up and tells its listeners each time the
/// sheet's detent changes, whether a drag, a tap or [animateTo] changed it.
/// As Flutter's `MenuController`, it follows the newest sheet shown with
/// it, its listeners moving along, and a sheet lets it go only while it
/// still holds it, so a sheet shown with the controller of one still
/// closing takes it.
///
/// See also:
///
///  * [GlassSheet.of], the same from inside the sheet.
///  * `showGlassSheet`, which takes it.
class GlassSheetController() extends ChangeNotifier {
  /// Creates a controller no sheet has taken yet.
  this;

  _SheetViewState? _sheet;

  /// Whether a sheet shown with this controller is up.
  bool get isAttached => _sheet != null;

  _SheetViewState _attached(String member) {
    final sheet = _sheet;
    if (sheet == null) {
      throw FlutterError('GlassSheetController.$member read with no sheet.');
    }
    return sheet;
  }

  /// The detent the sheet rests at or heads to.
  GlassSheetDetent get detent => _attached('detent').detent;

  /// The sheet's detents.
  List<GlassSheetDetent> get detents => _attached('detents').detents;

  /// The largest detent that leaves the page undimmed, null where every
  /// detent dims.
  GlassSheetDetent? get largestUndimmedDetent =>
      _attached('largestUndimmedDetent').largestUndimmedDetent;

  /// Moves the sheet to [detent] on the sheet's spring; does nothing with
  /// no sheet attached.
  void animateTo(GlassSheetDetent detent) => _sheet?.animateTo(detent);

  /// See [GlassSheet.invalidateDetents]; does nothing with no sheet
  /// attached.
  void invalidateDetents() => _sheet?.invalidateDetents();

  /// See [GlassSheet.setDetents]; does nothing with no sheet attached.
  void setDetents(
    List<GlassSheetDetent> detents, {
    GlassSheetDetent? selected,
    GlassSheetDetent? largestUndimmedDetent,
  }) => _sheet?.setDetents(
    detents,
    selected: selected,
    largestUndimmedDetent: largestUndimmedDetent,
  );

  void _attach(_SheetViewState sheet) {
    final held = _sheet;
    if (identical(held, sheet)) return;
    held?._detent.removeListener(notifyListeners);
    _sheet = sheet;
    sheet._detent.addListener(notifyListeners);
  }

  void _detach(_SheetViewState sheet) {
    if (!identical(_sheet, sheet)) return;
    sheet._detent.removeListener(notifyListeners);
    _sheet = null;
  }
}

// A sheet built with a restorationId keeps its detent under it; the motion
// reads the detent at its first layout.
mixin _RestoresDetent<W extends StatefulWidget>
    on State<W>, RestorationMixin<W> {
  RawGlassSheet get _spec;
  _DetentIndex get _detent;
  List<GlassSheetDetent> get detents;
  GlassSheetDetent get detent;

  final RestorableIntN _restoredDetent = RestorableIntN(null);
  bool _keeps = false;

  @override
  String? get restorationId => _spec.restorationId;

  @override
  void initState() {
    super.initState();
    _detent.addListener(_keepDetent);
  }

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_restoredDetent, 'detent');
    _keeps = true;
    final restored = _restoredDetent.value;
    if (initialRestore &&
        restored != null &&
        restored >= 0 &&
        restored < _spec.detents.length) {
      _detent.value = math.max(0, detents.indexOf(_spec.detents[restored]));
    }
    _keepDetent();
  }

  // The index in the sheet's own detents, which a restored route is built
  // with again: a detent only the app set later restores the initial one.
  void _keepDetent() {
    if (!_keeps) return;
    final kept = _spec.detents.indexOf(detent);
    _restoredDetent.value = kept < 0 ? null : kept;
  }

  @override
  void dispose() {
    _restoredDetent.dispose();
    super.dispose();
  }
}

// What is shown from inside a sheet stands on: the sheet's own stack. A
// form sheet's card takes nothing on it, as no measurement says it recedes
// or hides.
final class _SheetStack(final _SheetViewState _sheet) extends ChangeNotifier {
  // The presentation stacked on the sheet.
  GlassStackedPresence? _top;

  void _moved() => notifyListeners();

  void stack(GlassStackedPresence presence) {
    if (_sheet._stance is FormSheetStance || identical(presence, _top)) return;
    _top?.removeListener(_moved);
    _top = presence..addListener(_moved);
    notifyListeners();
  }

  void unstack(GlassStackedPresence presence) {
    if (!identical(presence, _top)) return;
    presence.removeListener(_moved);
    _top = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _top?.removeListener(_moved);
    _top = null;
    super.dispose();
  }
}

class const _SheetScope({
  required final _SheetViewState state,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_SheetScope oldWidget) => false;
}

/// Rebuilds what read the sheet with [GlassSheet.of] when its detent
/// changes, and nothing else.
class const _DetentScope({
  required final GlassSheet state,
  required _DetentIndex detent,
  required super.child,
}) extends InheritedNotifier<_DetentIndex> {
  this : super(notifier: detent);
}

/// The position of a sheet's detent in its detents.
class _DetentIndex() extends ChangeNotifier implements ValueListenable<int> {
  int _value = 0;

  @override
  int get value => _value;

  set value(int value) {
    if (value == _value) return;
    _value = value;
    notifyListeners();
  }

  /// Points at [index] of new detents, telling the listeners only where the
  /// detent [changed].
  void point(int index, {required bool changed}) {
    _value = index;
    if (changed) notifyListeners();
  }
}

/// The sheet's geometry in one frame.
@immutable
class const _Frame({
  required final double height,
  required final Matrix4 transform,
  required final RSuperellipse body,
  // The edge of the fused glass of a liquid zoom, in the container's
  // coordinates. Fusing rounds the glass's corners past the body's.
  final Path? glassEdge,
  // Whether a sheet stacked over this one hides it.
  final bool hidden = false,
  // The opacity of the black a sheet stacked over this one dims it with.
  final double cover = 0,
}) {}
