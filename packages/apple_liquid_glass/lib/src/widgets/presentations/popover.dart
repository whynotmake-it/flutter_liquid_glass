import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/ambient.dart';
import 'package:apple_liquid_glass/src/motion_laws/popover_motion.dart'
    show PopoverTuning;
import 'package:apple_liquid_glass/src/raw/anchor.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/sheet.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show SemanticsRole;
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassEnvironment;

part 'package:apple_liquid_glass/src/widgets/presentations/popover.style.g.dart';

/// The look of popovers; a null field leaves it to the theme's style, then the
/// default.
///
/// A popover that adapts to a sheet draws in the sheet's style with this
/// style's text.
///
/// See also:
///
///  * [showGlassPopover], which wears it.
///  * [GlassSheetStyle], the style of the sheet a popover adapts to.
@immutable
class const GlassPopoverStyle({
  /// The default text of the content, over 17 points in label.
  ///
  /// Measured on the iOS 27.2 simulator: 17 points is iOS's body size
  /// (typography passport, "Text styles and Dynamic Type").
  final TextStyle? textStyle,

  /// The tint of the popover's glass, or null for clear glass
  /// (`popoverPresentationController.backgroundColor`); on a phone, where
  /// the popover presents as a sheet, the sheet's background.
  final Color? backgroundColor,

  /// How much further in from the screen's sides the popover keeps, past the 10
  /// points it always keeps and the safe area, as UIKit's
  /// `popoverLayoutMargins` does; none by default.
  ///
  /// A popover that adapts to a sheet takes none: the sheet spans the screen.
  ///
  /// Measured: the 10 points (popover passport, "Sizes").
  final EdgeInsets? margin,
}) extends GlassStyle<GlassPopoverStyle> with _$GlassPopoverStyle {
  /// Creates a style.
  this;
}

/// Shows [builder]'s content in an iOS 27 popover next to its source and
/// completes with the result it is closed with.
///
/// UIKit: a view controller presented with `.popover`. SwiftUI: `popover`.
/// Flutter: none.
///
/// It points at [anchor] and follows it in the frame it moves, as the
/// anchor's widget reflows or slides with a page; an anchor whose widget
/// leaves keeps the popover where it pointed. The content
/// takes its own size, at most 1024 points and the screen less 10 points a
/// side; along a side where it takes all the room it is offered, however much,
/// as a list does, it has no size of its own and takes UIKit's default instead,
/// 320 points across and 480 down, within the screen. The popover places it
/// above, below, after or before the source as UIKit does and joins an arrow to
/// it, glass and arrow one body, 10 points from the screen's sides and up to
/// the safe area above and below. [permittedArrowDirections] limits it to the
/// sides whose arrow points one of these ways; it is not empty, and holds every
/// direction by default. Where no side holds it, it goes where it
/// keeps most of itself and is squeezed into the room beside or below the
/// source, or with `canOverlapAnchor` keeps its size and covers the source
/// (UIKit `canOverlapSourceViewRect`, false by default; [placePopover]). It
/// grows out of the arrow's tip on a spring of response 0.345 and shrinks back
/// into it on one of 0.373; under Reduce Motion it only fades. A tap outside,
/// Escape, Back (Android's predictive back shrinking it with the gesture) and a
/// screen reader's dismiss close it, and so does a scroll of what it was shown
/// from. Screen readers hear a dialog, named by [semanticLabel] when given, and
/// find the dimming as [GlassLocalizations.popoverDismissLabel].
///
/// With `isDismissible` false only Back and `Navigator.pop` close it, as
/// UIKit's `isModalInPresentation` keeps it up: a tap outside leaves it up
/// and calls `onDismissAttempt`, as `presentationControllerDidAttemptToDismiss`
/// is called, and neither Escape, a screen reader's dismiss nor a scroll is
/// offered. A `PopScope` in it that vetoes calls `onDismissAttempt` too.
/// `onDismissed` runs once the popover has gone, however it closed, as the
/// completion of UIKit's dismissal does; the returned future completes
/// earlier, when it starts to close.
///
/// With `modal` false the page below stays live, as UIKit's
/// `passthroughViews` let it be: touches outside reach the page and leave
/// the popover up, which Escape, Back, a scroll or `Navigator.pop` then
/// close. [GlassPopoverStyle.margin] keeps it further in from the screen's
/// sides. A popover that adapts to a sheet takes neither: the sheet is
/// modal and spans the screen.
///
/// Where the window is compact, [adaptation] decides per axis what the
/// popover presents as ([GlassPopoverAdaptation]): by default a sheet at its
/// large detent where the window is compact across
/// ([GlassEnvironment.horizontalSizeClass]: a phone in portrait, a narrow
/// window on a tablet), as UIKit adapts one in a horizontally compact
/// environment, and the popover where it is compact only in height (the Plus
/// and Pro Max in landscape). The sheet takes the popover's dismissal
/// options. The choice is made when the popover shows: a window whose size
/// class changes meanwhile keeps it. `routeSettings` names the route, the
/// sheet's too, as `showDialog`'s does. [glassPopoverRoute] is the route it
/// pushes.
///
/// The content reads no safe area and no keyboard in its `MediaQuery`: the
/// popover keeps clear of both.
///
/// The size class is the one at [context], the presenter's, as UIKit adapts
/// a popover by its presenter's traits: shown from a split view's column
/// narrower than [GlassEnvironment.regularWidthFrom], or from a form sheet,
/// whose content is compact across, the popover adapts too.
///
/// [style] sets the text of the content, the tint of the glass and the margin
/// over the theme's ([GlassPopoverStyle]). The popover is [RawGlassPopover]
/// with the popover's glass and the content's look; build on that core for a
/// popover of another look.
///
/// Fidelity. Measured: the default size, the 1024 point cap and the 10 point
/// margins (popover passport, "Sizes"); at runtime UIKit takes its larger
/// default, 375 by 667, only in a window at least 1024 tall, so an iPhone
/// always takes 320 by 480. Measured on an iPhone 16 Pro: the springs (alerts
/// passport, "Action sheet popover"). Measured on an iPhone in portrait: a
/// popover adapts there (presentation passport, "Popover on iPhone"). NEAR:
/// that the horizontal size class alone decides, so a phone regular across and
/// compact in height keeps the popover, is UIKit's documented adaptation, not
/// measured, and so is the adaptation of a popover shown from a compact column
/// or a form sheet in a regular window.
///
/// See also:
///
///  * [glassPopoverRoute], the route it pushes.
///  * [showGlassSheet], what it adapts to in a compact window.
///  * [RawGlassPopover], its core.
///  * `GlassMenuAnchor`, a menu on a control.
Future<T?> showGlassPopover<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required GlassAnchor anchor,
  GlassPopoverAdaptation adaptation = const GlassPopoverAdaptation(),
  Set<GlassPopoverArrowDirection> permittedArrowDirections =
      GlassPopoverArrowDirection.any,
  bool canOverlapAnchor = false,
  GlassPopoverStyle? style,
  String? semanticLabel,
  bool modal = true,
  bool isDismissible = true,
  VoidCallback? onDismissAttempt,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
  PresentationLevel level = PresentationLevel.window,
}) => showPresentation(
  context,
  glassPopoverRoute<T>(
    context: context,
    builder: builder,
    anchor: anchor,
    adaptation: adaptation,
    permittedArrowDirections: permittedArrowDirections,
    canOverlapAnchor: canOverlapAnchor,
    style: style,
    semanticLabel: semanticLabel,
    modal: modal,
    isDismissible: isDismissible,
    onDismissAttempt: onDismissAttempt,
    onDismissed: onDismissed,
    routeSettings: routeSettings,
  ),
  level: level,
);

/// The route [showGlassPopover] pushes, for a navigator that restores it:
/// build it in the static builder `Navigator.restorablePush` takes, and the
/// popover comes back after the app is restarted.
///
/// ```dart
/// @pragma('vm:entry-point')
/// static Route<void> _info(BuildContext context, Object? arguments) {
///   final [left, top, width, height] = (arguments! as List<Object?>)
///       .cast<double>();
///   return glassPopoverRoute<void>(
///     context: context,
///     anchor: GlassAnchor.rect(Rect.fromLTWH(left, top, width, height)),
///     builder: (context) => const Info(),
///   );
/// }
///
/// void showInfo() {
///   final box = context.findRenderObject()! as RenderBox;
///   final rect = box.localToGlobal(Offset.zero) & box.size;
///   Navigator.restorablePush(
///     context,
///     _info,
///     arguments: [rect.left, rect.top, rect.width, rect.height],
///   );
/// }
/// ```
///
/// Its parameters are [showGlassPopover]'s, and the popover is presented
/// from the navigator it is pushed on. The static builder has only the
/// navigator's context, so a restored popover points at a `GlassAnchor.rect`
/// passed in its arguments, as the widget it pointed at is gone, and it
/// adapts by the size classes at [context]. Pushed by
/// `Navigator.restorablePush` it does not close on a scroll of what it was
/// shown from, which only [showPresentation] tells a route.
///
/// See also:
///
///  * [showGlassPopover], which pushes it.
///  * [glassSheetRoute], the route of a sheet.
PresentationRoute<T> glassPopoverRoute<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required GlassAnchor anchor,
  GlassPopoverAdaptation adaptation = const GlassPopoverAdaptation(),
  Set<GlassPopoverArrowDirection> permittedArrowDirections =
      GlassPopoverArrowDirection.any,
  bool canOverlapAnchor = false,
  GlassPopoverStyle? style,
  String? semanticLabel,
  bool modal = true,
  bool isDismissible = true,
  VoidCallback? onDismissAttempt,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
}) {
  if (adaptation.adaptsTo(GlassEnvironment.of(context)) ==
      GlassPopoverAdaptsTo.sheet) {
    final look = GlassTheme.resolveStyle(
      context,
      style,
      const GlassPopoverStyle(),
    );
    return glassSheetRoute<T>(
      context: context,
      builder: builder,
      style: GlassSheetStyle(
        textStyle: look.textStyle,
        backgroundColor: look.backgroundColor,
      ),
      semanticLabel: semanticLabel,
      isDismissible: isDismissible,
      onDismissAttempt: onDismissAttempt,
      onDismissed: onDismissed,
      routeSettings: routeSettings,
    );
  }
  final opening = anchorLaidOut(anchor, caller: 'showGlassPopover');
  return PresentationRoute(
    settings: routeSettings,
    presentation: Presentation<T, PopoverMotion>(
      motion: (environment) => PopoverMotion(clock: environment.clock),
      builder: (context, motion) => GlassPresentationBoundary(
        level: GlassInterfaceLevel.elevated,
        child: _PopoverView(
          motion: motion,
          anchor: opening,
          permitted: permittedArrowDirections,
          canOverlapSource: canOverlapAnchor,
          style: style,
          builder: builder,
        ),
      ),
      dismiss: isDismissible
          ? DismissPolicy.all
          : const DismissPolicy({DismissTrigger.back}),
      semanticsLabel: semanticLabel,
      semanticsRole: SemanticsRole.dialog,
      barrierLabel: isDismissible
          ? GlassLocalizations.of(context).popoverDismissLabel
          : null,
      modal: modal ? null : (_) => false,
      onVeto: onDismissAttempt == null ? null : (_) => onDismissAttempt(),
      onDismissed: onDismissed == null ? null : (_) => onDismissed(),
      dismissesOnScroll: isDismissible,
      dismissesOnOutsideTap: modal,
    ),
  );
}

/// [anchor] with where it is as [caller] shows what points at it; throws
/// where it is not laid out: its widget is gone or has no size yet.
@internal
GlassAnchor anchorLaidOut(GlassAnchor anchor, {required String caller}) =>
    anchor.opening ??
    (throw FlutterError(
      'The anchor of $caller is not laid out: $anchor is gone or has no '
      'size yet.',
    ));

/// What a popover presents as where its presenter's window is compact.
///
/// See also:
///
///  * [GlassPopoverAdaptation], which picks one per axis.
enum GlassPopoverAdaptsTo() {
  /// The popover itself.
  popover,

  /// A sheet at its large detent, with the popover's content and dismissal
  /// options.
  sheet,
}

/// How a popover adapts where its presenter's window is compact, per axis.
///
/// UIKit: the presentation controller's `adaptivePresentationStyle(for:)`.
/// SwiftUI: `presentationCompactAdaptation(horizontal:vertical:)`.
///
/// Where the window is compact across ([GlassEnvironment.isRegularWidth]
/// false) [compactWidth] decides, and where it is compact in height
/// ([GlassEnvironment.isRegularHeight] false) [compactHeight] does; where
/// both are compact the popover presents as a sheet if either asks for one,
/// and where neither is it stays a popover.
@immutable
final class const GlassPopoverAdaptation({
  /// What the popover presents as where the window is compact across: a
  /// sheet by default, as UIKit adapts a popover on a phone in portrait.
  final GlassPopoverAdaptsTo compactWidth = GlassPopoverAdaptsTo.sheet,

  /// What the popover presents as where the window is compact in height: the
  /// popover by default, as UIKit keeps it on a phone in landscape that is
  /// regular across.
  final GlassPopoverAdaptsTo compactHeight = GlassPopoverAdaptsTo.popover,
}) {
  /// Adapts to [compactWidth] and [compactHeight].
  this;

  /// Adapts to nothing: the popover presents as itself in every window.
  static const none = GlassPopoverAdaptation(
    compactWidth: GlassPopoverAdaptsTo.popover,
  );

  /// What a popover presents as in [environment].
  GlassPopoverAdaptsTo adaptsTo(GlassEnvironment environment) {
    final width = environment.isRegularWidth ? null : compactWidth;
    final height = environment.isRegularHeight ? null : compactHeight;
    return width == GlassPopoverAdaptsTo.sheet ||
            height == GlassPopoverAdaptsTo.sheet
        ? GlassPopoverAdaptsTo.sheet
        : GlassPopoverAdaptsTo.popover;
  }

  @override
  bool operator ==(Object other) =>
      other is GlassPopoverAdaptation &&
      other.compactWidth == compactWidth &&
      other.compactHeight == compactHeight;

  @override
  int get hashCode => Object.hash(compactWidth, compactHeight);

  @override
  String toString() =>
      'GlassPopoverAdaptation(compactWidth: ${compactWidth.name}, '
      'compactHeight: ${compactHeight.name})';
}

class const _PopoverView({
  required final PopoverMotion motion,
  required final GlassAnchor anchor,
  required final Set<GlassPopoverArrowDirection> permitted,
  required final bool canOverlapSource,
  required final GlassPopoverStyle? style,
  required final WidgetBuilder builder,
}) extends StatefulWidget {
  @override
  State<_PopoverView> createState() => _PopoverViewState();
}

class _PopoverViewState() extends State<_PopoverView> {
  late final MotionSelection<double> _opacity = widget.motion.select(
    (m) => m.opacity,
  );

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(
      context,
      widget.style,
      const GlassPopoverStyle(),
    );
    final media = MediaQuery.of(context);
    final popover = RawGlassPopover(
      anchor: widget.anchor,
      motion: widget.motion,
      permittedArrowDirections: widget.permitted,
      canOverlapAnchor: widget.canOverlapSource,
      margin: look.margin ?? EdgeInsets.zero,
      glassBuilder: (context, details) =>
          PopoverGlass(details: details, tint: look.backgroundColor),
      child: MotionTransition(
        opacity: _opacity,
        child: GlassLookText(
          style: look.textStyle,
          child: GlassKeyboardInsets(
            data: media.removePadding(
              removeLeft: true,
              removeTop: true,
              removeRight: true,
              removeBottom: true,
            ),
            height: 0,
            restHeight: 0,
            child: NavigationBarWindow(
              size: BarRoom.presentedSizeOf(context),
              child: GlassEnvironmentOverride(
                windowControls: GlassWindowControls.none,
                barColumn: GlassBarColumn.none,
                occlusions: const [],
                child: GlassOwnBars(child: Builder(builder: widget.builder)),
              ),
            ),
          ),
        ),
      ),
    );
    return GlassTintDimming(progress: _opacity, child: popover);
  }
}

/// The glass of a popover: its content box and arrow as one outline, tinted
/// [tint].
@internal
class const PopoverGlass({
  /// The popover's shape and presence.
  required final GlassPopoverDetails details,

  /// The tint of the glass, or null for clear glass.
  final Color? tint,
  super.key,
}) extends StatefulWidget {
  /// The glass of the popover [details] describes.
  this;

  @override
  State<PopoverGlass> createState() => _PopoverGlassState();
}

class _PopoverGlassState() extends State<PopoverGlass> {
  late MotionSelection<GlassFrame> _frame = _frameNow();

  @override
  void didUpdateWidget(PopoverGlass oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A selection hears only the motions it reads, never a new shape: a new
    // selection is what makes the glass take the shape in this frame. The
    // old one, which the glass stops following, tracks nothing and needs no
    // dispose.
    if (oldWidget.details.shape != widget.details.shape ||
        !identical(oldWidget.details.opacity, widget.details.opacity)) {
      _frame = _frameNow();
    }
  }

  MotionSelection<GlassFrame> _frameNow() {
    final opacity = widget.details.opacity;
    final outline = widget.details.shape.outline;
    return MotionSelection(
      () => GlassFrame(
        shape: const LiquidRoundedSuperellipse(
          radius: PopoverTuning.cornerRadius,
        ),
        opacity: opacity.value,
        outline: outline,
      ),
      clock: opacity.clock,
    );
  }

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    role: GlassRole.panel,
    glass: switch (widget.tint) {
      final tint? => Glass.regular(
        tint: GlassDynamicColor.resolve(tint, context),
      ),
      null => const Glass.regular(),
    },
    frame: _frame,
    child: const SizedBox.expand(),
  );
}
