import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/ambient.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart'
    show SheetMotionLiquid, ZoomGlass;
import 'package:apple_liquid_glass/src/raw/sheet.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart'
    show
        GlassPageRoute,
        GlassZoomSource,
        zoomGlassOf,
        zoomSourceOf,
        zoomsFromGlass;
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassFrame, GlassSheetDetent;
export 'package:apple_liquid_glass/motion/animation.dart' show Projection;
export 'package:apple_liquid_glass/motion_laws.dart'
    show
        EdgeAttachedSheetStance,
        FloatingSheetStance,
        FormSheetStance,
        FullScreenSheetStance,
        SheetStance;
export 'package:apple_liquid_glass/raw.dart'
    show
        GlassSheetController,
        GlassSheetPlacement,
        GlassSheetSizing,
        RawGlassSheetBackgroundDetails,
        RawGlassSheetDragHandleDetails;

part 'package:apple_liquid_glass/src/widgets/presentations/sheet.style.g.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/sheet_parts.dart';

/// The look of sheets, and of popovers that adapt to one; a null field
/// leaves it to the theme's style, then the default.
///
/// See also:
///
///  * [showGlassSheet], which wears it.
///  * `GlassPopoverStyle`, the style of popovers.
@immutable
class const GlassSheetStyle({
  /// The opaque fill of a sheet that fills the screen or sits under another;
  /// `GlassColors.systemBackground` at the elevated level by default: white
  /// in light and 0x1C1C1E in dark.
  ///
  /// Measured on the iOS simulator (sheets passport, "Background").
  final Color? backgroundColor,

  /// The drag handle; 0x3C3C43 at 30 percent in light and 0xEBEBF5 at 30
  /// percent in dark, tertiaryLabel's color, by default.
  ///
  /// Measured on the iOS 27.2 simulator (colors passport, "Labels and
  /// separators").
  final Color? dragHandleColor,

  /// The default text of the content, over 17 points in label.
  ///
  /// Measured on the iOS 27.2 simulator: 17 points is iOS's body size
  /// (typography passport, "Text styles and Dynamic Type").
  final TextStyle? textStyle,

  /// The radius of the sheet's corners, or null for UIKit's: 38 at the top and,
  /// below the large detent, the display's less 8 at the bottom (UIKit
  /// `preferredCornerRadius`, SwiftUI `presentationCornerRadius`).
  ///
  /// A floating sheet takes it at all four corners, a docked one at its top
  /// two, its bottom resting square. A sheet clear of the window's edges on a
  /// tablet takes it at all four, 32 by default.
  ///
  /// Measured on the iOS 27.2 simulator (sheets passport, "Corner radii").
  final double? cornerRadius,

  /// The card of a form sheet ([GlassSheetSizing.form]) in a tablet's window
  /// regular in width and height, as UIKit's form sheet takes the
  /// `preferredContentSize` of what it presents; null for the measured card,
  /// which follows the screen: 540 x 620 on a screen up to 1024 points long,
  /// 580 x 660 on the 11 and 13 inch iPads and 620 x 700 past 1590.
  ///
  /// The card stays inside the window's safe area, centered, as UIKit's does. A
  /// form sheet with detents below the large one takes its width alone and
  /// stands from the safe area's top to its bottom. A form sheet of a size of
  /// its own follows UIKit's documentation, not a measurement.
  ///
  /// Measured: UIKit's form sheet sizes, taken 20 points taller as the 11 and
  /// 13 inch iPads draw them on the iOS 27.2 simulator.
  final Size? formSize,

  /// Builds the sheet's background in place of [GlassSheetBackground]: the
  /// glass it floats on and the fill it docks into.
  ///
  /// It runs when the sheet's placement or look changes, not as the sheet
  /// moves: the outline and the fill reach it as listenables in its
  /// details. It runs below the sheet, so [GlassSheet.of] inside it
  /// rebuilds it alone when the detent changes, as a background that
  /// differs by detent needs. The sheet's content reads glass or fill by
  /// the details' fill, whatever the builder draws.
  ///
  /// Null leaves it to the theme's builder, then [GlassSheetBackground].
  final GlassSheetBackgroundBuilder? backgroundBuilder,

  /// Builds what the drag handle band at the sheet's top draws in place of
  /// [GlassSheetDragHandle].
  ///
  /// The sheet keeps the band around what it draws: its place, its 44
  /// point target, its semantics and the steps through the detents a tap,
  /// a key or a screen reader takes. Screen readers read the band, not what
  /// the builder draws. What it returns lays out loosely
  /// below the band's top 6 points, centered, in at most 60 by 38 points;
  /// a little taller on a sheet that hangs from the bottom edge, whose band
  /// grows to stay 44 points tall on screen as the sheet scales down at its
  /// smaller detents. It runs where the band shows:
  /// a sheet with a drag handle or more than one detent, never a form
  /// sheet's card or a sheet that covers the window; and again only when
  /// the detent, the detents, the drag handle or the look change.
  ///
  /// Null leaves it to the theme's builder, then [GlassSheetDragHandle].
  final GlassSheetDragHandleBuilder? dragHandleBuilder,

  /// The springs and the release the sheet moves on in place of the
  /// measured ones.
  ///
  /// It merges field by field: an instance's fling velocity keeps the
  /// theme's spring. Null leaves it to the theme's style, then the measured
  /// motion. The sheet reads it once, when it is shown, from the context it
  /// is shown from.
  final GlassSheetMotionStyle? motion,
}) extends GlassStyle<GlassSheetStyle> with _$GlassSheetStyle {
  /// Creates a style.
  this;
}

/// The springs and the release a glass sheet moves on in place of the
/// measured iOS 27 ones; a null field leaves it to the theme's style, then
/// the measured motion.
///
/// UIKit and SwiftUI: none, their sheets move on the system's spring.
/// Flutter: `showModalBottomSheet`'s `sheetAnimationStyle`.
///
/// The rest of the law stays measured: the swell and the stretch under a
/// finger, the rubber band past the detents, the rise over the keyboard and
/// the release of a form sheet's card. A sheet reads it once, when it is
/// shown, from the context it is shown from: a theme that changes while it
/// shows leaves its springs as they were, as Flutter's route transitions
/// read their theme when they are pushed. Under Reduce Motion the sheet
/// moves on the measured law, whatever this says.
///
/// Fidelity. UIKit gives an app no say over a sheet's motion, so a sheet on
/// other springs no longer moves as iOS's.
///
/// See also:
///
///  * [GlassSheetStyle.motion], which holds it.
///  * `GlassMenuMotionStyle`, the same for menus.
@immutable
class const GlassSheetMotionStyle({
  /// The spring the sheet comes in, leaves and moves between its detents
  /// on, and its fill turns between glass and opaque on.
  ///
  /// Null keeps the measured one: critically damped, of response 0.344
  /// seconds.
  final Spring? spring,

  /// The spring a release at [flingVelocity] or faster settles on.
  ///
  /// Null keeps the measured one: the measured spring's response at a
  /// damping ratio of 0.8.
  final Spring? flingSpring,

  /// How far the velocity of a release carries the sheet's top before the
  /// sheet settles on the detent nearest to where it lands, or leaves the
  /// screen where that is nearer.
  ///
  /// Null keeps the measured one: 0.099 seconds of the velocity ahead, as
  /// `Projection.fast` (UIKit's fast deceleration), and nothing below 250
  /// points per second.
  final Projection? release,

  /// The release speed, in points per second, from which a release that
  /// would settle where it started goes one detent on in its direction, or
  /// off the screen from the smallest detent, and settles on [flingSpring].
  ///
  /// Null keeps the measured 1000.
  final double? flingVelocity,
}) with Diagnosticable, _$GlassSheetMotionStyle {
  /// Creates a style.
  this;

  /// The style between [a] and [b] at [t].
  static GlassSheetMotionStyle? lerp(
    GlassSheetMotionStyle? a,
    GlassSheetMotionStyle? b,
    double t,
  ) => _$lerpGlassSheetMotionStyle(a, b, t);
}

/// Package-internal members of [GlassSheetStyle].
@internal
extension GlassSheetStyleInternal on GlassSheetStyle {
  /// [style] over the theme's style over the defaults at [context], with
  /// the background and the drag handle colors set and resolved.
  ///
  /// The other fields keep null as their default: a null text style leaves
  /// the content's own, a null corner radius UIKit's and a null form size
  /// the measured card. A style this returned comes back as it is.
  static GlassSheetStyle resolve(BuildContext context, GlassSheetStyle? style) {
    if (style != null && (_resolved[style] ?? false)) return style;
    Color resolved(Color color) =>
        GlassDynamicColor.plain(GlassDynamicColor.resolve(color, context));
    final look = GlassTheme.resolveStyle(
      context,
      style,
      const GlassSheetStyle(
        backgroundColor: GlassColors.systemBackground,
        dragHandleColor: _Colors.dragHandle,
      ),
    );
    final result = look.copyWith(
      backgroundColor: resolved(look.backgroundColor!),
      dragHandleColor: resolved(look.dragHandleColor!),
    );
    _resolved[result] = true;
    return result;
  }

  static final _resolved = Expando<bool>('resolved sheet style');
}

/// Shows an iOS 27 sheet over the page and completes with the result it
/// is closed with.
///
/// UIKit: `UISheetPresentationController`. SwiftUI: `sheet` with
/// `presentationDetents`. Flutter: `showModalBottomSheet`,
/// `showCupertinoSheet`.
///
/// [builder] builds the content; `Navigator.pop(context, result)` inside
/// it closes the sheet with a result. `detents` lists the heights it rests
/// at, such as [GlassSheetDetent.medium] and [GlassSheetDetent.large];
/// `showDragHandle` adds the handle, and `isDismissible` false keeps the
/// sheet up until the app closes it. A vertical scroll view in the content
/// with no controller of its own hands its drags to the sheet on Android
/// and iOS, where Flutter gives such a view the primary scroll controller;
/// elsewhere, below a nested navigator, or with a controller of its own, it
/// passes [GlassSheet.scrollControllerOf] as its controller to do so, as
/// the sample does to hand off on every platform. The [context] needs a
/// [Navigator] above it, as any `WidgetsApp` gives; with `level` at its
/// default the sheet covers the whole app, bars and tabs included.
///
/// ```dart
/// Future<void> showFilters(BuildContext context) async {
///   await showGlassSheet<void>(
///     context: context,
///     detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
///     showDragHandle: true,
///     builder: (context) => ListView(
///       controller: GlassSheet.scrollControllerOf(context),
///       children: const [Text('Filters')],
///     ),
///   );
/// }
/// ```
///
/// A floating sheet is a `GlassSurface`: liquid glass on the liquid
/// renderer, blurred and lit glass on the fake renderer, and a translucent
/// fill with a hairline rim on the flat renderer. It shows no shadow: the
/// sheet clips its glass to its body, as UIKit's clip cuts its shadow away.
/// A docked sheet is an opaque fill on every renderer. The sheet sits on the
/// outermost navigator, so it draws with the renderer of a `GlassScope`
/// above that navigator, such as one in `WidgetsApp.builder`, and flat
/// with none.
///
/// The sheet rests at one of its `detents`, the first or `initialDetent`
/// to begin with. Below [GlassSheetDetent.large] it floats on glass 8
/// points from the screen's sides and bottom with the display's corners;
/// at the large detent it docks, opaque and square at the bottom. It moves
/// between them on UIKit's critically damped spring of response 0.344, or
/// on the springs of the style's [GlassSheetStyle.motion]: a
/// drag carries it and rubber-bands past its largest and smallest
/// detents, a release picks the detent its speed projects to, a drag down
/// past the smallest dismisses it, and a tap at its top cycles to the next
/// detent.
///
/// [style] sets the sheet's look over the theme's: the fill, the drag
/// handle, the text, the corners, a form sheet's size and the springs, or
/// builders that draw the background and the handle ([GlassSheetStyle]).
///
/// Detents at or below `largestUndimmedDetent` leave the page undimmed
/// and touchable; the others dim it 20 percent. A keyboard raises every
/// detent by its height. A drag on the content's main scrollable, the one
/// that hands its drags to the sheet, moves the sheet first while the
/// content is at its top, and expands it toward its largest detent when
/// `scrollingExpandsSheet`. A floating sheet swells under a touch and
/// stretches along a drag, as UIKit's sheets do; `scalesOnTouch` false
/// keeps it its size and shape under a finger, as some apps' sheets are,
/// Maps' among them. Back and `Navigator.pop` close it; a drag
/// down, a tap on the dimming, Escape and a screen reader's dismiss close
/// it when `isDismissible`. With `isDismissible` false a drag down and a
/// tap on the dimming leave it up and call `onDismissAttempt`, and Escape
/// and a screen reader's dismiss are not offered; a `PopScope` in it that
/// vetoes calls `onDismissAttempt` too. Android's predictive back drags
/// the sheet down with the gesture and dismisses it on commit.
/// `onDetentChanged` hears the detents the user picks; a
/// [GlassSheetController] passed as `controller` reads and sets the detent
/// from outside the sheet.
/// `onDismissed` runs once the sheet has gone, however it closed, as
/// SwiftUI's `sheet(onDismiss:)` and the completion of UIKit's dismissal
/// do; the returned future completes earlier, when the sheet starts to
/// close. `routeSettings` names the sheet's route, as `showDialog`'s does,
/// so an app can tell it from an alert on the same navigator.
///
/// The sheet rises over the keyboard by [GlassKeyboard.heightOf], frame by
/// frame, so it also follows a finger that drags the keyboard down from a
/// [GlassKeyboardDismissRegion] inside it. Its content sees the part of the
/// keyboard over the sheet, in the sheet's own points, as its bottom view
/// inset ([GlassKeyboard.heightOf]), as UIKit's keyboard layout guide reads
/// in a sheet, and its bottom padding without it, as Flutter gives padding
/// at the view: content that resizes by the view insets (a page scaffold, a
/// `GlassKeyboardBar`) ends above the keyboard, and a bare scroll view does
/// not, as at the view. Where the keyboard comes to rest reads in the same
/// points ([GlassKeyboard.of]).
///
/// The band at the sheet's top, where a tap cycles the detents, is also
/// the sheet's detent control for the keyboard and screen readers: a
/// target of 44 points named [GlassLocalizations.sheetDragHandleLabel] around
/// the drag handle (or where it would be), a focus stop whose arrows, Page
/// Up and Page Down, Home and End step between the detents, read as its
/// value with increase and decrease actions. Screen readers hear the sheet
/// as a dialog named by [semanticLabel], and find the dimming as
/// [GlassLocalizations.sheetDismissLabel] when a tap on it dismisses.
///
/// A sheet shown from inside another stacks on it, as UIKit's sheets do:
/// the page keeps the lower sheet's dim, and the upper one dims the lower
/// one's area by 0.6 of it in step with its own progress. Under a docked
/// lower sheet the upper one docks 10 points lower, and the lower one
/// recedes as the upper one comes in, by 16 points a side on a phone up to
/// 402 wide (20 wider), its top kept where it was so a band of it shows
/// above (not under Reduce Motion). A lower sheet below its large detent
/// hides once the upper one has come in, and shows again as it leaves.
/// The sheet is a [GlassStackHost]: a presentation of the app's own stacks
/// a [GlassStackedPresence] on it the same way, and a sheet shown from
/// inside an app's presentation that places a host stacks on that host
/// (`GlassPresentationBoundary.stackHost`). A form sheet's card takes
/// nothing on it: a presentation shown from a card leaves it drawn, with no
/// dim under the presentation (not measured on UIKit).
///
/// On a hinge, or a fold half open, that splits the screen from top to
/// bottom, the sheet stands in the part left of it, up to the band's
/// center, in either reading direction, its content keeping out of the
/// band, as UIKit's page sheet does on the iPhone Duo at 99 degrees. The
/// dimming covers the whole screen. A band across the screen, as in the
/// laptop posture, leaves the sheet across it, as UIKit's.
///
/// Where the window is compact in height, a phone in landscape, the sheet
/// covers the whole window at every detent, docked, with the display's
/// corners and no drag handle, as UIKit's page sheet does there; a drag
/// still dismisses it.
///
/// In a tablet's window regular in width and height with room for it, the
/// sheet stands clear of the window's edges, as UIKit's page sheet does on
/// an iPad: 936 points wide (928 in a window wider than tall and at least
/// 1024 points tall), centered, from the safe area's top (44 points lower
/// in a window wider than tall) to the safe area's bottom, with corners of
/// 32 at every detent, never docking. Its detents measure its own height,
/// the medium one 0.56 of the largest. A window too narrow for it, the 11
/// inch iPads' in portrait, hangs the sheet from its bottom edge across
/// it, as a phone's.
///
/// With [sizing] set to [GlassSheetSizing.form], on a tablet in a window
/// regular in width and height the sheet is UIKit's form sheet instead: a
/// glass card centered in the window with corners of 32, 580 x 660 on the
/// 11 and 13 inch iPads (540 x 620 on a screen up to 1024 points long, 620
/// x 700 past 1590), that slides up from below the window on the sheet's
/// spring as the page dims, and rises to keep its center at half the
/// keyboard's top. It stands at that size and does not follow a finger; a
/// release moving down at 1000 points per second, or 450 points down from
/// where the drag started, dismisses it. Its content reads
/// a compact width, as UIKit's does. With a detent other than the large one
/// it is a column of the card's width instead, which rests at its detents on
/// the window's bottom safe area; [placement] stands that column in the
/// middle, the default, or 25 points in from the window's leading or trailing
/// side, and does nothing for any other sheet.
///
/// With a [source], shown by a [GlassZoomSource], the sheet zooms out of
/// it as UIKit's sheet with the zoom transition does
/// (`preferredTransition = .zoom`): its container grows from the source's
/// frame to the sheet's at its detent, its content drawn at its size scaled
/// to fit the container from its top leading corner, its corners turning
/// from the source's to the sheet's, and the source's look, stretched over
/// the container, crossfades into it; dismissed, it zooms back into the
/// source wherever the source has moved, the source hidden meanwhile.
/// Dragged below its smallest detent it shrinks under the finger instead of
/// sliding, as the zoomed page of a [GlassPageRoute] does, and let go far or
/// fast enough it zooms into the source from there. Under Reduce Motion it
/// slides in and out, the source in place.
///
/// Where the source is a glass control, as a `GlassButton`, and the sheet
/// stands on its default glass, the sheet grows out of the control's glass
/// as UIKit's liquid morph grows it: its glass swells from a droplet at the
/// control's center while the control's glass drifts into it and flattens,
/// the two fused into one body, the control's label riding its glass as
/// the sheet's content fades in; dismissed, the sheet shrinks into the
/// droplet as the control's glass flows back and regains its shape. The
/// opaque fill of a docked sheet comes and goes with its content. A control
/// smaller than its source, as a button on a card, leaves the source a card.
///
/// Fidelity. Measured on an iPhone 16 Pro: the spring between detents and the
/// release (sheets passport, "Motion" and "Release"). Measured: the corners,
/// with the floating glass one outline whose rim runs unbroken round the bottom
/// corners as UIKit's does (sheets passport, "Corners"), and a sheet stacked on
/// another (sheets passport, "Sheet on sheet"). Measured on the iOS 27.2
/// simulator: the frames of a sheet clear of the window's edges, with the
/// detents medium and large, on the iPad Pro 11, Air 11 and Air 13 in both
/// orientations, and a form sheet's release. A form sheet's size at screen
/// sizes other than the 11 and 13 inch iPads' follows UIKit's sizes, taken 20
/// points taller as those measure. NEAR: on the iPhone Duo half open a floating
/// sheet stands where UIKit's page sheet does, 8 points short of the crease
/// (fold passport, "Presentations and the crease"); docked it fills the part up
/// to the crease, where UIKit's page sheet, never docking on that display,
/// floats. NEAR: a form sheet's release speed and travel lie inside measured
/// bands (984 to 1032 points per second, 429.5 to 477.5 points on a 660 point
/// card), and whether the travel follows a card of another height is not
/// measured. NEAR: its glass is the floating page sheet's; UIKit's material is
/// not measured. NEAR, not measured: a sheet's width at text sizes past the
/// default (896 points of content kept); where 936 turns to 928 between
/// landscape windows 834 and 1024 points tall; why its top stands lower in
/// landscape; the frame of a sheet with one detent, which takes the frame
/// measured with two; the 16 point margins of a window with a safe area at both
/// sides; and a window with no safe area, as a desktop's, where the sheet meets
/// the window's bottom edge, stays on glass, slides up from below the window
/// and keeps the phone's law for its swell and stretch under a finger, a
/// keyboard and a sheet stacked on it. Measured on the simulator, not on a
/// device: the zoom's springs and the law of its drag, the zoomed page's; NEAR,
/// fitted to device films: its crossfade (sheets passport, "Spec - zoom from a
/// source").
/// Sampled on a device, the liquid zoom's springs and delays (sheets passport,
/// "Spec - liquid zoom from a glass source"); NEAR: its fusion is the menu's
/// envelope, the control's glass rests at least 24 points inside the sheet
/// where a third of the way to its center falls outside it, and a sheet docked
/// at its large detent closes on the medium detent's springs, where UIKit
/// shrinks its height faster, into an 11.9 point circle. NEAR, not measured:
/// the fill of a docked sheet comes and goes over the fused glass with the
/// sheet's content; a container taller for its width than the sheet, as a short
/// detent's out of a tall source, is covered by the sheet scaled to its height
/// and cut at the sheet's trailing side. Not ported: UIKit's form sheet cuts
/// itself to its detents.
///
/// See also:
///
///  * [glassSheetRoute], the route it pushes.
///  * [GlassSheetController], which reads and moves it from outside.
///  * `showGlassPopover`, content beside its source.
///  * `showGlassFullScreen`, a page over the whole screen.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<GlassSheetDetent> detents = const [GlassSheetDetent.large],
  GlassSheetDetent? initialDetent,
  GlassSheetDetent? largestUndimmedDetent,
  bool showDragHandle = false,
  bool isDismissible = true,
  bool scrollingExpandsSheet = true,
  bool scalesOnTouch = true,
  GlassSheetStyle? style,
  String? semanticLabel,
  ValueChanged<GlassSheetDetent>? onDetentChanged,
  GlassSheetController? controller,
  VoidCallback? onDismissAttempt,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
  GlassSheetSizing sizing = GlassSheetSizing.page,
  GlassSheetPlacement placement = GlassSheetPlacement.automatic,
  PresentationLevel level = PresentationLevel.window,
  MotionSource? source,
}) => showPresentation(
  context,
  glassSheetRoute<T>(
    context: context,
    source: source,
    builder: builder,
    detents: detents,
    initialDetent: initialDetent,
    largestUndimmedDetent: largestUndimmedDetent,
    showDragHandle: showDragHandle,
    isDismissible: isDismissible,
    scrollingExpandsSheet: scrollingExpandsSheet,
    scalesOnTouch: scalesOnTouch,
    style: style,
    semanticLabel: semanticLabel,
    onDetentChanged: onDetentChanged,
    controller: controller,
    onDismissAttempt: onDismissAttempt,
    onDismissed: onDismissed,
    routeSettings: routeSettings,
    sizing: sizing,
    placement: placement,
  ),
  level: level,
);

/// The route [showGlassSheet] pushes, for a navigator that restores it:
/// build it in the static builder `Navigator.restorablePush` takes, as
/// Flutter's `CupertinoSheetRoute` is pushed, and the sheet comes back
/// after the app is restarted, at the detent it rested at under
/// [restorationId]; a form sheet ([GlassSheetSizing.form]) has no detent of
/// its own to restore.
///
/// ```dart
/// @pragma('vm:entry-point')
/// static Route<void> _filters(BuildContext context, Object? arguments) =>
///     glassSheetRoute<void>(
///       context: context,
///       restorationId: 'filters',
///       detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
///       builder: (context) => const Filters(),
///     );
///
/// void filter() => Navigator.restorablePush(context, _filters);
/// ```
///
/// Its parameters are [showGlassSheet]'s; a [controller] and callbacks given in
/// the static builder come back with it, and the sheet is presented from the
/// navigator it is pushed on. [restorationId] restores the detent only where
/// the route itself is restored; a sheet pushed without restoration keeps
/// nothing.
///
/// See also:
///
///  * [showGlassSheet], which pushes it.
///  * `glassPopoverRoute`, the route of a popover.
PresentationRoute<T> glassSheetRoute<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<GlassSheetDetent> detents = const [GlassSheetDetent.large],
  GlassSheetDetent? initialDetent,
  GlassSheetDetent? largestUndimmedDetent,
  bool showDragHandle = false,
  bool isDismissible = true,
  bool scrollingExpandsSheet = true,
  bool scalesOnTouch = true,
  GlassSheetStyle? style,
  String? semanticLabel,
  ValueChanged<GlassSheetDetent>? onDetentChanged,
  GlassSheetController? controller,
  VoidCallback? onDismissAttempt,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
  GlassSheetSizing sizing = GlassSheetSizing.page,
  GlassSheetPlacement placement = GlassSheetPlacement.automatic,
  String? restorationId,
  MotionSource? source,
}) {
  assert(detents.isNotEmpty, 'a sheet rests at a detent');
  final spec = _SheetSpec(
    source: source,
    builder: builder,
    detents: detents,
    initialDetent: initialDetent,
    largestUndimmedDetent: largestUndimmedDetent,
    showDragHandle: showDragHandle,
    scrollingExpandsSheet: scrollingExpandsSheet,
    style: style,
    onDetentChanged: onDetentChanged,
    controller: controller,
    restorationId: restorationId,
    sizing: sizing,
    placement: placement,
  );

  final host = glassSheetStackedOn(
    context,
    GlassPresentationBoundary.maybeStackHostOf(context),
    sizing: sizing,
    placement: placement,
    detented: detents.any((detent) => !detent.isLarge),
  );
  final stack = GlassSheetStackHost();
  final dismiss = isDismissible
      ? DismissPolicy.all
      : const DismissPolicy({DismissTrigger.back});
  final barrierLabel = isDismissible
      ? GlassLocalizations.of(context).sheetDismissLabel
      : null;
  final given = GlassTheme.givenStyle(context, style)?.motion;
  return PresentationRoute(
    settings: routeSettings,
    presentation: Presentation<T, SheetMotion>(
      source: source,
      motion: (environment) {
        final own = environment.traits.reduceMotion ? null : given;
        return SheetMotion.presented(
          dismissible: isDismissible,
          scalesOnTouch: scalesOnTouch,
          spring: own?.spring,
          flingSpring: own?.flingSpring,
          release: own?.release,
          flingVelocity: own?.flingVelocity,
          clock: environment.clock,
        );
      },
      // The band first, so what the route reads around the sheet is read in
      // the part of the window the sheet stands in.
      builder: (context, motion) => GlassSheetBand(
        child: GlassPresentationBoundary(
          level: GlassInterfaceLevel.elevated,
          stackHost: stack,
          child: _SheetAssembly(
            motion: motion,
            spec: spec,
            stack: stack,
            stackedOn: host,
          ),
        ),
      ),
      // Back and Navigator.pop close it either way.
      dismiss: dismiss,
      dim: host != null
          ? null
          : (motion) =>
                motion.isLaidOut ? motion.dimOpacity * motion.dimming : 0,
      modal: (motion) => !motion.isLaidOut || motion.dimming > 0,
      onVeto: onDismissAttempt == null ? null : (_) => onDismissAttempt(),
      onDismissed: onDismissed == null ? null : (_) => onDismissed(),
      semanticsLabel: semanticLabel,
      semanticsRole: SemanticsRole.dialog,
      barrierLabel: barrierLabel,
    ),
  );
}

/// What [showGlassSheet] was asked for.
@immutable
class const _SheetSpec({
  required final MotionSource? source,
  required final WidgetBuilder builder,
  required final List<GlassSheetDetent> detents,
  required final GlassSheetDetent? initialDetent,
  required final GlassSheetDetent? largestUndimmedDetent,
  required final bool showDragHandle,
  required final bool scrollingExpandsSheet,
  required final GlassSheetStyle? style,
  required final ValueChanged<GlassSheetDetent>? onDetentChanged,
  required final GlassSheetController? controller,
  required final String? restorationId,
  required final GlassSheetSizing sizing,
  required final GlassSheetPlacement placement,
}) {}

// The glass sheet on its core: the look resolved where the sheet stands,
// the presentation's dismissal, and the content's bars and material.
class const _SheetAssembly({
  required final SheetMotion motion,
  required final _SheetSpec spec,
  // The sheet's own stack, which what is shown from inside it stands on.
  required final GlassSheetStackHost stack,
  // The presentation this one was shown from, which it stacks on.
  required final GlassStackHost? stackedOn,
}) extends StatefulWidget {
  @override
  State<_SheetAssembly> createState() => _SheetAssemblyState();
}

class _SheetAssemblyState() extends State<_SheetAssembly> {
  // The app's content, one widget for the sheet's life: a new wrapper
  // around it leaves the app's builder alone.
  late final Widget _app = GlassOwnBars(
    child: Builder(builder: widget.spec.builder),
  );

  // The core runs a builder again when it is a new function, so each is
  // made again only when what it draws with changes: the look, by value.
  GlassSheetStyle? _look;
  late RawGlassSheetBackgroundBuilder _background;
  late RawGlassSheetDragHandleBuilder _dragHandle;
  NavigationBarSize? _bars;
  TextStyle? _textStyle;
  WidgetBuilder? _content;
  // The glass of the source the sheet zooms out of, read as each zoom
  // starts; null for a source of no glass of its own.
  ({ZoomGlass glass, ValueGetter<RenderBox?> content})? _sourceGlass;

  ZoomGlass? _readSourceGlass() {
    final source = widget.spec.source;
    _sourceGlass = source == null ? null : zoomGlassOf(source);
    return _sourceGlass?.glass;
  }

  // The source's content draws in the sheet only while the sheet holds the
  // source: the source paints it again from the frame it is let go.
  RenderBox? _sourceContentBox() => switch (widget.spec.source) {
    final source? when source.isHidden => _sourceGlass?.content(),
    _ => null,
  };

  // Whether the sheet may grow out of its source's glass, decided as it is
  // first built, so that a sheet zooming out of a flat source, or of none,
  // builds none of what the liquid zoom draws.
  late final bool _mayGrowFromGlass = switch (widget.spec.source) {
    final source? => zoomsFromGlass(source),
    null => false,
  };

  void _resolved(GlassSheetStyle look) {
    if (look == _look) return;
    _look = look;
    _background = (context, details) {
      final glass = GlassSheetBackgroundDetails(
        frame: details.frame,
        fill: details.fill,
        stance: details.stance,
        style: look,
      );
      return look.backgroundBuilder?.call(context, glass) ??
          GlassSheetBackground(details: glass);
    };
    _dragHandle = (context, details) {
      final glass = GlassSheetDragHandleDetails(
        shown: details.shown,
        detent: details.detent,
        detents: details.detents,
        style: look,
      );
      return GlassMaterialScope(
        glass: glassSheetGlassOf(context),
        child: Builder(
          builder: (context) =>
              look.dragHandleBuilder?.call(context, glass) ??
              GlassSheetDragHandle(details: glass),
        ),
      );
    };
  }

  // A sheet is no part of the window's first row or of the Duo's column:
  // its bars lie flat, as UIKit's do, in the bar size of the place it
  // stands in.
  WidgetBuilder _contentOf(NavigationBarSize bars, TextStyle? textStyle) {
    if (_content case final content?
        when bars == _bars && textStyle == _textStyle) {
      return content;
    }
    _bars = bars;
    _textStyle = textStyle;
    return _content = (context) => NavigationBarWindow(
      size: bars,
      rowTop: NavigationBarWindow.sheetRowTop,
      sheet: true,
      child: GlassEnvironmentOverride(
        windowControls: GlassWindowControls.none,
        barColumn: GlassBarColumn.none,
        occlusions: const [],
        child: GlassMaterialScope(
          glass: glassSheetGlassOf(context),
          child: GlassLookText(style: textStyle, child: _app),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final look = GlassSheetStyleInternal.resolve(context, spec.style);
    _resolved(look);
    // A background of the app's own is no glass the source's could fuse
    // with: such a sheet zooms as a card.
    widget.motion.glassSource =
        _mayGrowFromGlass && look.backgroundBuilder == null
        ? _readSourceGlass
        : null;
    final handle = PresentationHandle.of(context);
    return RawGlassSheet(
      motion: widget.motion,
      builder: _contentOf(BarRoom.presentedSizeOf(context), look.textStyle),
      canDismiss: () => handle.canDismiss(DismissTrigger.interaction),
      onDismiss: () => handle.dismiss(DismissTrigger.interaction),
      dismissing: _Dismissing(handle),
      detents: spec.detents,
      initialDetent: spec.initialDetent,
      largestUndimmedDetent: spec.largestUndimmedDetent,
      showDragHandle: spec.showDragHandle,
      scrollingExpandsSheet: spec.scrollingExpandsSheet,
      onDetentChanged: spec.onDetentChanged,
      controller: spec.controller,
      restorationId: spec.restorationId,
      sizing: spec.sizing,
      placement: spec.placement,
      cornerRadius: look.cornerRadius,
      formSize: look.formSize,
      backgroundBuilder: _background,
      dragHandleBuilder: _dragHandle,
      stackedOn: widget.stackedOn,
      stackHost: widget.stack,
      sourceLook: switch (spec.source) {
        final source? => zoomSourceOf(source)?.child,
        null => null,
      },
      sourceContent: _mayGrowFromGlass
          ? _SourceContent(motion: widget.motion, content: _sourceContentBox)
          : null,
    );
  }
}

// What a glass source draws on its glass, drawn live where the source's
// glass is in each frame of a liquid zoom, scaled with it, as its look
// fades (SheetMotionLiquid.liquid); it covers the sheet's container.
class const _SourceContent({
  required final SheetMotion motion,
  required final ValueGetter<RenderBox?> content,
}) extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSourceContent(motion, content);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSourceContent renderObject,
  ) => renderObject
    ..motion = motion
    ..content = content;
}

class _RenderSourceContent(
  var SheetMotion _motion,
  var ValueGetter<RenderBox?> content,
) extends RenderBox {
  this : _frames = _framesOf(_motion);

  MotionSelection<Object?> _frames;
  final _fade = LayerHandle<OpacityLayer>();
  final _place = LayerHandle<TransformLayer>();
  // Whether a liquid zoom draws, the only time this composites.
  bool _drawing = false;

  // The source's content as this last drew it. Drawn here, its layer hangs
  // in this layer tree, where the source's own paint does not find it.
  RenderBox? _lent;

  // Hands the source's content back: its parent paints again and takes the
  // content's layer back into the source's layer tree. Outside paint, as a
  // paint marks no other box to paint.
  void _giveBack() {
    final lent = _lent;
    _lent = null;
    if (lent != null && lent.attached) lent.parent?.markNeedsPaint();
  }

  void _changed() {
    final drawing = _frames.value != null;
    if (drawing != _drawing) {
      _drawing = drawing;
      markNeedsCompositingBitsUpdate();
    }
    if (_lent != null && (!drawing || content() == null)) _giveBack();
    markNeedsPaint();
  }

  static MotionSelection<Object?> _framesOf(SheetMotion motion) =>
      motion.select((m) {
        final liquid = m.liquid;
        return liquid == null ? null : (liquid.drop, liquid.look);
      });

  SheetMotion get motion => _motion;
  set motion(SheetMotion value) {
    if (identical(value, _motion)) return;
    _motion = value;
    if (attached) _frames.removeListener(_changed);
    _frames = _framesOf(value);
    if (attached) {
      _frames.addListener(_changed);
      _changed();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _drawing = _frames.value != null;
    _frames.addListener(_changed);
  }

  @override
  void detach() {
    _frames.removeListener(_changed);
    _giveBack();
    super.detach();
  }

  @override
  void dispose() {
    _fade.layer = null;
    _place.layer = null;
    super.dispose();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get alwaysNeedsCompositing => _drawing;

  @override
  void paint(PaintingContext context, Offset offset) {
    final liquid = _motion.liquid;
    final box = content();
    if (liquid == null || box == null || liquid.look <= 0) {
      _fade.layer = null;
      _place.layer = null;
      return;
    }
    final from = liquid.source;
    final to = liquid.drop.outerRect;
    final scale = from.isEmpty
        ? 0.0
        : math.min(to.width / from.width, to.height / from.height);
    final place = Matrix4.translationValues(to.center.dx, to.center.dy, 0)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-from.center.dx, -from.center.dy, 0, 1)
      ..multiply(box.getTransformTo(this));
    _lent = box;
    _fade.layer = context.pushOpacity(
      offset,
      (liquid.look * 255).round(),
      (context, offset) {
        _place.layer = context.pushTransform(
          true,
          offset,
          place,
          (context, offset) => context.paintChild(box, offset),
          oldLayer: _place.layer,
        );
      },
      oldLayer: _fade.layer,
    );
  }
}

// Whether the presentation closes, as the sheet reads it at each touch:
// the handle's own answer, which a dismissal begun in a build already
// gives while its notifier waits for the build to end.
final class const _Dismissing(final PresentationHandle _handle)
    implements ValueListenable<bool> {
  @override
  bool get value => _handle.isDismissing;

  @override
  void addListener(VoidCallback listener) =>
      _handle.dismissing.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _handle.dismissing.removeListener(listener);
}

/// The colors of a sheet, light and dark (simulator).
abstract final class _Colors() {
  static const dragHandle = GlassDynamicColor.withBrightness(
    color: Color(0x4D3C3C43),
    darkColor: Color(0x4DEBEBF5),
  );
}
