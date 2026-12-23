import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/media.dart';
import 'package:apple_liquid_glass/src/raw/zone_states_mirror.dart';
import 'package:apple_liquid_glass/src/widgets/controls/text_field.dart'
    show GlassTextFieldBorderStyle;
import 'package:apple_liquid_glass/src/widgets/controls/text_loupe.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/edit_menu.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/popover.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassAlertMetrics, GlassPopoverArrowDirection;
export 'package:apple_liquid_glass/motion/animation.dart' show MotionSelection;
export 'package:apple_liquid_glass/motion/presentation.dart'
    show PresentationLevel, PresentationRoute;
export 'package:apple_liquid_glass/raw.dart' show GlassAnchor;

part 'package:apple_liquid_glass/src/widgets/presentations/alert.style.g.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/alert_look.dart';
part 'package:apple_liquid_glass/src/widgets/presentations/alert_view.dart';

enum _Role() {
  normal,
  cancel,
  destructive,
}

/// The form of an alert's body: how its actions stand, and whether it draws
/// a platter of its own.
///
/// UIKit: `UIAlertController.Style`, with an action sheet in a popover as
/// its own form.
enum GlassAlertForm() {
  /// An alert: two actions whose labels fit stand side by side, the cancel
  /// action first; more, or longer ones, stand in a column, the cancel
  /// action last.
  alert,

  /// An action sheet without an anchor: its actions stand in a column, the
  /// cancel action last.
  actionSheet,

  /// An action sheet in a popover: its actions stand in a column without the
  /// cancel action, which a tap outside the popover chooses, and the body
  /// draws no platter and does not lift, since the popover is its glass.
  popover,
}

/// Builds the body of an alert or an action sheet from [GlassAlertDetails].
typedef GlassAlertBuilder = Widget Function(
  BuildContext context,
  GlassAlertDetails details,
);

/// What [showGlassAlert] and [showGlassActionSheet] give the builder of their
/// body.
///
/// See also:
///
///  * [GlassAlertStyle.builder], which takes them.
///  * [GlassAlert], the default body, built from the same values.
@immutable
final class const GlassAlertDetails({
  /// The actions as the app gave them, in its order; [GlassAlertActions]
  /// orders and stands them as [form] says.
  required final List<GlassAlertAction> actions,

  /// The form the presentation shows: [GlassAlertForm.popover] at an anchor.
  required final GlassAlertForm form,

  /// The presentation's opacity, from 0 hidden to 1 shown, which the default
  /// body fades its glass and content by; the presentation dims what lies
  /// under the body by it.
  required final MotionSelection<double> opacity,

  /// Chooses an action: the presentation closes and completes with it, then
  /// runs its `onPressed`. A disabled action is not chosen.
  required final ValueChanged<GlassAlertAction> onChosen,

  /// The title, or null for none.
  final Widget? title,

  /// The message, or null for none.
  final Widget? message,

  /// The text fields of an alert, in order; an action sheet has none.
  final List<GlassAlertTextField> textFields = const [],
}) {
  /// Details of a body that shows [actions].
  this;
}

/// The look of alerts and action sheets; a null field leaves it to the theme's
/// style, then the default.
///
/// Fidelity. Measured on an iPhone 16 Pro, iOS 27: the defaults (alerts
/// passport, "Alert").
///
/// See also:
///
///  * [showGlassAlert] and [showGlassActionSheet], which wear it.
@immutable
class const GlassAlertStyle({
  /// The title, over the theme's headline style, 17 points in label,
  /// semibold above a message and regular alone.
  final TextStyle? titleTextStyle,

  /// The message, over the theme's subheadline style, 15 points in
  /// secondaryLabel, under a title, or its body style, 17 points in label,
  /// without one.
  final TextStyle? messageTextStyle,

  /// The action labels, over the theme's body style, 17 points, in medium.
  final TextStyle? actionTextStyle,

  /// The label of an action; label by default.
  final Color? actionColor,

  /// The label of a destructive action; systemRed by default.
  final Color? destructiveActionColor,

  /// The label of the default action; by default the color that reads on
  /// [defaultActionFillColor], as a prominent glass button's label
  /// ([GlassThemeData.primaryContrastingColor], not measured on an
  /// alert).
  final Color? defaultActionColor,

  /// The capsule behind an action; tertiarySystemFill by default.
  final Color? actionFillColor,

  /// The capsule behind the default action; the theme's primary color,
  /// then systemBlue, by default.
  final Color? defaultActionFillColor,

  /// The geometry of the platter, its text, fields and buttons, and of its
  /// place on the screen; null leaves it to the theme, then
  /// [GlassAlertMetrics.ios].
  final GlassAlertMetrics? metrics,

  /// Builds the body in place of [GlassAlert], or null for [GlassAlert].
  ///
  /// [showGlassAlert] and [showGlassActionSheet] call it inside their
  /// `GlassPresentationBoundary`, dim what lies under it, and place and
  /// scale what it gives as they do their own body, or put it in the
  /// popover; the body fades itself by [GlassAlertDetails.opacity], as
  /// [GlassAlert] does, and completes the presentation with the action it
  /// passes to [GlassAlertDetails.onChosen]. The default body's parts,
  /// [GlassAlertActions] and [GlassAlertFields], build into an app's own.
  /// The other fields are the default body's.
  final GlassAlertBuilder? builder,
}) extends GlassStyle<GlassAlertStyle> with _$GlassAlertStyle {
  /// Creates a style.
  this;
}

/// One button of an alert or an action sheet.
///
/// UIKit: `UIAlertAction`. SwiftUI: a `Button` in `alert` or
/// `confirmationDialog`. Flutter: `CupertinoDialogAction`.
///
/// See also:
///
///  * [showGlassAlert] and [showGlassActionSheet], which take them.
@immutable
class GlassAlertAction {
  /// Creates an action showing [child].
  const GlassAlertAction({
    required this.child,
    this.onPressed,
    this.isDefaultAction = false,
    this.enabled = true,
    this.enabledListenable,
    this.statesController,
    this.focusNode,
  }) : assert(
         enabledListenable == null || enabled,
         'enabledListenable decides; leave enabled true.',
       ),
       _role = _Role.normal;

  /// Creates the action that cancels: it goes first in a row of two buttons
  /// and last in a column, and Escape, Back and a screen reader's dismiss
  /// choose it.
  const GlassAlertAction.cancel({
    required this.child,
    this.onPressed,
    this.isDefaultAction = false,
    this.enabled = true,
    this.enabledListenable,
    this.statesController,
    this.focusNode,
  }) : assert(
         enabledListenable == null || enabled,
         'enabledListenable decides; leave enabled true.',
       ),
       _role = _Role.cancel;

  /// Creates an action that destroys data: its label is red.
  const GlassAlertAction.destructive({
    required this.child,
    this.onPressed,
    this.isDefaultAction = false,
    this.enabled = true,
    this.enabledListenable,
    this.statesController,
    this.focusNode,
  }) : assert(
         enabledListenable == null || enabled,
         'enabledListenable decides; leave enabled true.',
       ),
       _role = _Role.destructive;

  /// The button's label.
  ///
  /// An alert of two actions measures a [Text] label, plain or rich, in the
  /// style's [GlassAlertStyle.actionTextStyle] at the text size setting, and
  /// sets the two buttons side by side when both labels fit half the
  /// platter. A label of another widget, or a [Text.rich] that holds a
  /// [WidgetSpan], has no width to measure, so its buttons stand in a
  /// column.
  final Widget child;

  /// Called once the alert has gone after the user chose this action, as
  /// UIKit calls an action's handler after the dismissal.
  final VoidCallback? onPressed;

  /// Whether this is the preferred action: its button is filled with the
  /// accent color, its label semibold, and it takes the focus when the
  /// alert opens, so Return chooses it.
  final bool isDefaultAction;

  /// Whether the button takes taps; a disabled one keeps its fill and draws its
  /// label in tertiary label color, and a disabled default one loses its accent
  /// fill.
  ///
  /// Measured on an iPhone 16 Pro, iOS 27.0.1 (alerts passport, "Disabled
  /// actions").
  final bool enabled;

  /// Whether the button takes taps as it changes while the alert shows, in
  /// place of [enabled]: an OK that waits for a field's text (UIKit
  /// `isEnabled` set from a text field's handler).
  ///
  /// The listenable alone decides, so an action that passes one leaves
  /// [enabled] true.
  final ValueListenable<bool>? enabledListenable;

  /// The button's states as it shows, for the app to follow: pressed while a
  /// finger holds it, hovered, focused while focus shows, and disabled while
  /// it takes no taps.
  ///
  /// The alert writes it only when they change, and never disposes it.
  final WidgetStatesController? statesController;

  /// The node the button takes focus with; null for one of the alert's own.
  ///
  /// The alert never disposes it.
  final FocusNode? focusNode;

  /// Whether the button takes taps now.
  bool get isEnabled => enabledListenable?.value ?? enabled;

  final _Role _role;

  /// Whether this action cancels.
  bool get isCancel => _role == _Role.cancel;

  /// Whether this action destroys data.
  bool get isDestructive => _role == _Role.destructive;
}

/// A text field of an alert: one row of the group of fields under the
/// message.
///
/// UIKit: `UIAlertController.addTextField(configurationHandler:)`.
/// SwiftUI: a `TextField` or `SecureField` in `alert`. Flutter: none.
///
/// See also:
///
///  * [showGlassAlert], which shows the fields.
///  * `GlassTextField`, a text field outside an alert.
@immutable
class const GlassAlertTextField({
  /// The text, or null for the field's own.
  final TextEditingController? controller,

  /// The field's focus, or null for its own: an app moves the focus to a
  /// field with it, as after a check of what was typed. The first field
  /// takes the focus when the alert opens either way.
  final FocusNode? focusNode,

  /// What the empty field shows, and what accessibility reads after its
  /// value; null for nothing.
  final String? placeholder,

  /// Whether the text shows as dots, as a password does.
  final bool obscureText = false,

  /// The keyboard, or null for text.
  final TextInputType? keyboardType,

  /// The keyboard's action key, or null for the platform's default.
  final TextInputAction? textInputAction,

  /// How the keyboard capitalizes what the user types.
  final TextCapitalization textCapitalization = TextCapitalization.sentences,

  /// Whether the keyboard corrects what the user types.
  final bool autocorrect = true,

  /// Whether the keyboard suggests words.
  final bool enableSuggestions = true,

  /// What the platform's autofill may fill the field with, or null.
  final Iterable<String>? autofillHints,

  /// What the field passes its text through as the user edits it.
  final List<TextInputFormatter>? inputFormatters,

  /// Called with the text as the user edits it.
  final ValueChanged<String>? onChanged,

  /// Called with the text when the user submits it from the keyboard.
  final ValueChanged<String>? onSubmitted,

  /// What accessibility reads for the field, or null for its placeholder.
  final String? semanticLabel,
}) {
  /// Creates a field.
  this;
}

/// Shows an iOS 27 alert and completes with the action chosen.
///
/// Closed without a choice, it completes with the cancel action, or null
/// where there is none.
///
/// UIKit: `UIAlertController` with the alert style. SwiftUI: `alert`.
/// Flutter: `showCupertinoDialog` with a `CupertinoAlertDialog`.
///
/// Pass a [title], an optional [message] and the [actions]: a
/// [GlassAlertAction] for each button, [GlassAlertAction.cancel] for the
/// one that cancels and [GlassAlertAction.destructive] for one that
/// destroys data. Each action's `onPressed` runs once the alert has gone.
/// [textFields] stand under the message as one group, a
/// [GlassAlertTextField] a row, and the first takes the focus when the
/// alert opens; give each a controller to read what was typed.
/// [style] changes its colors and its geometry, or builds a body of the
/// app's own ([GlassAlertStyle.builder]). The [context] needs a [Navigator]
/// above it, as any `WidgetsApp` gives; with [level] at its default the
/// alert covers the whole app, bars and tabs included.
///
/// ```dart
/// Future<void> confirmDelete(BuildContext context) async {
///   await showGlassAlert(
///     context: context,
///     title: const Text('Delete the note?'),
///     message: const Text('This cannot be undone.'),
///     actions: [
///       const GlassAlertAction.cancel(child: Text('Cancel')),
///       GlassAlertAction.destructive(
///         child: const Text('Delete'),
///         onPressed: () => debugPrint('deleted'),
///       ),
///     ],
///   );
/// }
/// ```
///
/// The platter is a `GlassSurface`: liquid glass on the liquid renderer,
/// blurred and lit glass on the fake renderer, and a translucent fill with
/// a hairline rim and a soft shadow on the flat renderer. The alert sits
/// on the outermost navigator, so it draws with the renderer of a
/// `GlassScope` above that navigator, such as one in `WidgetsApp.builder`,
/// and flat with none.
///
/// A platter 320 points wide with corners of 34 holds the [title], the
/// [message] and the [actions], two side by side when their labels fit
/// and a column otherwise, over a black dimming at 20 percent. It presents
/// by fading in with the dimming while it shrinks from 1.199 times its
/// size, and leaves by fading, on one critically damped spring of response
/// 0.275 s; under Reduce Motion it presents at its size. A finger slides
/// between the buttons and chooses the one it lifts from, lifting the
/// whole platter as a glass button lifts. Each button is a focus stop:
/// the default action has the focus when the alert opens, Tab and the
/// arrows move between the buttons, and Return and Space choose the
/// focused one.
/// Escape, Back (Android's predictive back fading the alert with the
/// gesture) and a screen reader's dismiss choose the cancel action;
/// without one they do nothing, and neither does a tap outside. Screen
/// readers hear an alert dialog named by the title, or the message
/// without one, or [GlassLocalizations.alertLabel]. `routeSettings` names
/// the alert's route, as `showDialog`'s does. `onDismissed` runs once the
/// alert has gone, after the chosen action's `onPressed`, as the completion
/// of UIKit's dismissal does, also when the app closed it with
/// `Navigator.pop`. [glassAlertRoute] is the route it pushes.
///
/// On a view that a hinge or fold splits, the alert stands on the part
/// closest to [anchorPoint], in global coordinates, or on the part at the
/// start of the reading direction without it, as `showCupertinoDialog`
/// places a dialog.
///
/// While the alert is up, the tint of everything under it is grey: the
/// grey of its luminance at 0.8 of its alpha, switched in as the alert is
/// halfway in and out as it is halfway out, as iOS dims a window's tint
/// under an alert; the alert's own colors stay.
///
/// Fidelity. Measured on an iPhone 16 Pro: the presenting spring and the 1.199
/// scale (alerts passport, "Alert"). Measured: the platter's size, layout and
/// dimming (alerts passport, "Alert") and, on the iOS 27.2 simulator, the grey
/// tint under the alert (colors passport, "Tint dimming"). NEAR: the default
/// action's label on a light accent takes the prominent glass button's white or
/// black, not measured on an alert.
///
/// See also:
///
///  * [showGlassActionSheet], for a choice that comes from a control.
///  * [glassAlertRoute], the route it pushes.
///  * [GlassAlertAction], its buttons.
///  * `showCupertinoDialog`, Flutter's way to the same.
Future<GlassAlertAction?> showGlassAlert({
  required BuildContext context,
  Widget? title,
  Widget? message,
  List<GlassAlertTextField> textFields = const [],
  List<GlassAlertAction> actions = const [],
  GlassAlertStyle? style,
  Offset? anchorPoint,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
  PresentationLevel level = PresentationLevel.window,
}) => showPresentation(
  context,
  glassAlertRoute(
    context: context,
    title: title,
    message: message,
    textFields: textFields,
    actions: actions,
    style: style,
    anchorPoint: anchorPoint,
    onDismissed: onDismissed,
    routeSettings: routeSettings,
  ),
  level: level,
);

/// The route [showGlassAlert] pushes, for a navigator that restores it:
/// build it in the static builder `Navigator.restorablePush` takes, and the
/// alert comes back after the app is restarted.
///
/// ```dart
/// @pragma('vm:entry-point')
/// static Route<GlassAlertAction> _confirm(
///   BuildContext context,
///   Object? arguments,
/// ) => glassAlertRoute(
///   context: context,
///   title: const Text('Delete the note?'),
///   actions: const [
///     GlassAlertAction.cancel(child: Text('Cancel')),
///     GlassAlertAction.destructive(child: Text('Delete')),
///   ],
/// );
///
/// void confirm() => Navigator.restorablePush(context, _confirm);
/// ```
///
/// Its parameters are [showGlassAlert]'s, and the alert is presented from
/// the navigator it is pushed on; the actions' handlers and the text fields'
/// controllers given in the static builder come back with it, not what was
/// typed into a field before the restart.
///
/// See also:
///
///  * [showGlassAlert], which pushes it.
///  * [glassActionSheetRoute], the route of an action sheet.
PresentationRoute<GlassAlertAction> glassAlertRoute({
  required BuildContext context,
  Widget? title,
  Widget? message,
  List<GlassAlertTextField> textFields = const [],
  List<GlassAlertAction> actions = const [],
  GlassAlertStyle? style,
  Offset? anchorPoint,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
}) => PresentationRoute(
  settings: routeSettings,
  presentation: _alert(
    title: title,
    message: message,
    textFields: textFields,
    actions: actions,
    style: style,
    form: GlassAlertForm.alert,
    strings: GlassLocalizations.of(context),
    dimming: GlassColors.dimmingOpacityOf(
      GlassTraits.of(context).brightness,
    ),
    anchorPoint: anchorPoint,
    onDismissed: onDismissed,
  ),
);

/// Shows an iOS 27 action sheet and completes with the action chosen.
///
/// Closed without a choice, it completes with the cancel action, or null
/// where there is none.
///
/// UIKit: `UIAlertController` with the action sheet style. SwiftUI:
/// `confirmationDialog`. Flutter: `showCupertinoModalPopup` with a
/// `CupertinoActionSheet`.
///
/// With an [anchor], usually the control that summoned it, the action sheet
/// is a glass popover 240 points wide pointing at it, as iOS 27 presents one
/// on an iPhone: it grows out of its arrow's tip and shrinks back into it,
/// follows the anchor as [showGlassPopover] does, does not lift under a
/// finger and leaves the cancel action out, which a tap outside chooses.
/// [permittedArrowDirections] says which ways its arrow may point, and so
/// on which sides of the anchor it may stand: every one by default.
/// Without an anchor an action sheet is an alert whose actions stand in a
/// column with the cancel action last; a tap outside chooses the cancel
/// action, or closes it without one, and screen readers find the dimming as
/// [GlassLocalizations.actionSheetDismissLabel]. The keys and screen
/// readers reach its buttons as an alert's. On a view that a hinge or fold
/// splits, it stands on the part of its anchor, or without one, of
/// [anchorPoint] as [showGlassAlert] places an alert. [style] changes its
/// look as it changes an alert's. `routeSettings` names its route, as
/// `showDialog`'s does.
/// `onDismissed` runs once it has gone, after the chosen action's
/// `onPressed`, as [showGlassAlert]'s does. [glassActionSheetRoute] is the
/// route it pushes.
///
/// Fidelity. Measured on iOS 27: the popover's 240 points (alerts passport,
/// "Action sheet popover").
///
/// See also:
///
///  * [showGlassAlert], for a message the user answers.
///  * [glassActionSheetRoute], the route it pushes.
///  * [showGlassPopover], a popover of any content.
Future<GlassAlertAction?> showGlassActionSheet({
  required BuildContext context,
  Widget? title,
  Widget? message,
  List<GlassAlertAction> actions = const [],
  GlassAnchor? anchor,
  GlassAlertStyle? style,
  Offset? anchorPoint,
  Set<GlassPopoverArrowDirection> permittedArrowDirections =
      GlassPopoverArrowDirection.any,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
  PresentationLevel level = PresentationLevel.window,
}) => showPresentation(
  context,
  glassActionSheetRoute(
    context: context,
    title: title,
    message: message,
    actions: actions,
    anchor: anchor,
    style: style,
    anchorPoint: anchorPoint,
    permittedArrowDirections: permittedArrowDirections,
    onDismissed: onDismissed,
    routeSettings: routeSettings,
  ),
  level: level,
);

/// The route [showGlassActionSheet] pushes, for a navigator that restores
/// it: build it in the static builder `Navigator.restorablePush` takes, as
/// [glassAlertRoute] is built, and the action sheet comes back after the app
/// is restarted.
///
/// Its parameters are [showGlassActionSheet]'s, and the action sheet is
/// presented from the navigator it is pushed on. The static builder has only
/// the navigator's context, so a restored action sheet with an anchor points
/// at a `GlassAnchor.rect` passed in its arguments, as [glassPopoverRoute]
/// shows.
///
/// See also:
///
///  * [showGlassActionSheet], which pushes it.
///  * [glassAlertRoute], the route of an alert.
PresentationRoute<GlassAlertAction> glassActionSheetRoute({
  required BuildContext context,
  Widget? title,
  Widget? message,
  List<GlassAlertAction> actions = const [],
  GlassAnchor? anchor,
  GlassAlertStyle? style,
  Offset? anchorPoint,
  Set<GlassPopoverArrowDirection> permittedArrowDirections =
      GlassPopoverArrowDirection.any,
  VoidCallback? onDismissed,
  RouteSettings? routeSettings,
}) {
  final opening = anchor == null
      ? null
      : anchorLaidOut(anchor, caller: 'showGlassActionSheet');
  return PresentationRoute(
    settings: routeSettings,
    presentation: _alert(
      title: title,
      message: message,
      actions: actions,
      style: style,
      form: anchor == null
          ? GlassAlertForm.actionSheet
          : GlassAlertForm.popover,
      strings: GlassLocalizations.of(context),
      dimming: GlassColors.dimmingOpacityOf(
        GlassTraits.of(context).brightness,
      ),
      anchor: opening,
      anchorPoint: anchorPoint,
      permitted: permittedArrowDirections,
      onDismissed: onDismissed,
    ),
  );
}

Presentation<GlassAlertAction, PresentedProgress> _alert({
  required Widget? title,
  required Widget? message,
  required List<GlassAlertAction> actions,
  required GlassAlertStyle? style,
  required GlassAlertForm form,
  required GlassLocalizations strings,
  required double dimming,
  List<GlassAlertTextField> textFields = const [],
  GlassAnchor? anchor,
  Offset? anchorPoint,
  Set<GlassPopoverArrowDirection> permitted = GlassPopoverArrowDirection.any,
  VoidCallback? onDismissed,
}) {
  final cancel = _cancelOf(actions);
  final actionSheet = form != GlassAlertForm.alert;
  // An alert without a cancel action waits for one of its buttons, and one
  // whose cancel action is disabled waits until it is enabled (its view
  // holds the pop back); an action sheet always closes on Escape, Back and
  // a screen reader's dismiss, with its cancel action or none.
  final closable = actionSheet || cancel != null;
  return Presentation(
    motion: (environment) => anchor == null
        ? AlertMotion(clock: environment.clock)
        : PopoverMotion(clock: environment.clock),
    builder: (context, motion) => GlassPresentationBoundary(
      level: GlassInterfaceLevel.elevated,
      child: _AlertView(
        motion: motion,
        title: title,
        message: message,
        textFields: textFields,
        actions: actions,
        style: style,
        form: form,
        anchor: anchor,
        anchorPoint: anchorPoint,
        permitted: permitted,
      ),
    ),
    dismiss: DismissPolicy({
      if (actionSheet) DismissTrigger.outsideTap,
      ...closable
          ? DismissPolicy.allButOutside.triggers
          : {DismissTrigger.interaction},
    }),
    dim: anchor == null
        ? (motion) => dimming * (motion as AlertMotion).dimming
        : null,
    dismissResult: cancel,
    onDismissed: (action) {
      if (action == null || action.isEnabled) action?.onPressed?.call();
      onDismissed?.call();
    },
    semanticsLabel:
        glassLabelTextOf(title) ??
        glassLabelTextOf(message) ??
        strings.alertLabel,
    // As Flutter's CupertinoActionSheet: a sheet of choices is a dialog,
    // only an alert interrupts.
    semanticsRole: actionSheet
        ? SemanticsRole.dialog
        : SemanticsRole.alertDialog,
    barrierLabel: actionSheet ? strings.actionSheetDismissLabel : null,
  );
}

GlassAlertAction? _cancelOf(List<GlassAlertAction> actions) {
  for (final action in actions) {
    if (action.isCancel) return action;
  }
  return null;
}

List<GlassAlertAction> _ordered(
  List<GlassAlertAction> actions, {
  required bool row,
  required GlassAlertForm form,
}) {
  final cancel = [
    for (final a in actions)
      if (a.isCancel) a,
  ];
  final rest = [
    for (final a in actions)
      if (!a.isCancel) a,
  ];
  if (form == GlassAlertForm.popover) return rest;
  return row ? [...cancel, ...rest] : [...rest, ...cancel];
}

// The look of an alert at [context]: [own] over the theme's style over the
// defaults.
GlassAlertStyle _lookOf(BuildContext context, GlassAlertStyle? own) =>
    GlassTheme.resolveStyle(context, own, _defaults(context, own));

// The full defaults, whose default action label reads on the fill the app
// gave, or on the tint.
GlassAlertStyle _defaults(BuildContext context, GlassAlertStyle? own) {
  final fill =
      GlassTheme.givenStyle(context, own)?.defaultActionFillColor ??
      GlassTheme.tintOf(context);
  return GlassAlertStyle(
    actionColor: GlassTheme.colorsOf(context).label,
    destructiveActionColor: GlassColors.systemRed,
    defaultActionColor: GlassTheme.contentColorOf(
      context,
    )(GlassDynamicColor.resolve(fill, context)),
    actionFillColor: GlassColors.tertiarySystemFill,
    defaultActionFillColor: fill,
    metrics: GlassAlertMetrics.ios,
  );
}

class const _AlertView({
  // An AlertMotion, or a PopoverMotion for an action sheet with a source.
  required final PresentedProgress motion,
  required final Widget? title,
  required final Widget? message,
  required final List<GlassAlertTextField> textFields,
  required final List<GlassAlertAction> actions,
  required final GlassAlertStyle? style,
  required final GlassAlertForm form,
  required final GlassAnchor? anchor,
  required final Offset? anchorPoint,
  final Set<GlassPopoverArrowDirection> permitted =
      GlassPopoverArrowDirection.any,
}) extends StatefulWidget {
  @override
  State<_AlertView> createState() => _AlertViewState();
}

/// The body of an iOS 27 alert or action sheet: the platter with the title,
/// the message, the text fields and the actions, without the presentation
/// around it.
///
/// UIKit: the view of a `UIAlertController`. Flutter: `CupertinoAlertDialog`,
/// which `showCupertinoDialog` presents.
///
/// [showGlassAlert] and [showGlassActionSheet] present it; an app's own route,
/// surface or [GlassAlertStyle.builder] shows it anywhere. [onChosen] hears
/// the action the user chooses: in the presentation it closes it with the
/// action, elsewhere the app decides what follows.
///
/// ```dart
/// GlassAlert(
///   title: const Text('Delete the note?'),
///   actions: const [
///     GlassAlertAction.cancel(child: Text('Cancel')),
///     GlassAlertAction.destructive(child: Text('Delete')),
///   ],
///   onChosen: (action) => debugPrint('chose ${action.isCancel}'),
/// )
/// ```
///
/// The platter is a `GlassSurface` the style's [GlassAlertMetrics.width]
/// wide, or as wide as its box allows, with corners of
/// [GlassAlertMetrics.cornerRadius]; a finger on it lifts it as a glass
/// button lifts, and [opacity] fades its glass and its content, opaque when
/// null. The text fields are [GlassAlertFields], and the actions stand and
/// answer as [GlassAlertActions] says, their zones spanning the platter so a
/// finger that leaves a button over the title comes back onto another. The
/// content scrolls when it is taller than its box. In the
/// [GlassAlertForm.popover] form it is [GlassAlertMetrics.popoverWidth] wide
/// and draws no platter: the popover around it is its glass.
///
/// See also:
///
///  * [showGlassAlert] and [showGlassActionSheet], which present it.
///  * [GlassAlertActions] and [GlassAlertFields], its parts.
class const GlassAlert({
  /// The actions, one button each, in the app's order; the [form] orders
  /// them.
  required final List<GlassAlertAction> actions,

  /// Called with the action the user chooses; never with a disabled one.
  required final ValueChanged<GlassAlertAction> onChosen,

  /// The title, in headline text: semibold above a message, regular alone.
  final Widget? title,

  /// The message, in subheadline secondary text under a title, or body text
  /// alone.
  final Widget? message,

  /// The text fields, one group under the message; the first takes the
  /// focus when the body is first built.
  final List<GlassAlertTextField> textFields = const [],

  /// How the actions stand and whether the body draws its platter.
  final GlassAlertForm form = GlassAlertForm.alert,

  /// The look, over the theme's and the defaults.
  final GlassAlertStyle? style,

  /// The body's opacity, from 0 to 1, or null for opaque.
  final MotionSelection<double>? opacity,
  super.key,
}) extends StatefulWidget {
  /// Creates the body of an alert.
  this;

  @override
  State<GlassAlert> createState() => _GlassAlertState();
}

/// The buttons of an alert or an action sheet, ordered, stood and answering
/// as iOS 27's do.
///
/// UIKit: the actions of a `UIAlertController`. Flutter: the actions of a
/// `CupertinoAlertDialog`.
///
/// In the [GlassAlertForm.alert] form two actions whose labels fit half the
/// box stand side by side, the cancel action first; otherwise they stand in
/// a column, the cancel action last, and the [GlassAlertForm.popover] form
/// leaves the cancel action out. Each is a capsule
/// [GlassAlertMetrics.buttonHeight] tall in the style's colors. A finger
/// slides between the buttons and chooses the one it lifts from, with a
/// selection click as it reaches another; a disabled one takes nothing.
/// Each button is a focus stop: the enabled default action takes the focus
/// when it is first built, unless it stands in the builder body of an alert
/// shown with text fields, whose first takes it as UIKit raises the
/// keyboard; the arrows move between the buttons and Return and Space
/// choose the focused one. Screen readers hear each as a button
/// named by its label.
///
/// It is as wide as its box, which bounds it, or as wide as the platter's
/// buttons in an unbounded one.
///
/// See also:
///
///  * [GlassAlert], the body it stands in.
///  * [GlassAlertAction], one button.
class const GlassAlertActions({
  /// The actions, in the app's order; the [form] orders them.
  required final List<GlassAlertAction> actions,

  /// Called with the action the user chooses; never with a disabled one.
  required final ValueChanged<GlassAlertAction> onChosen,

  /// How the actions stand.
  final GlassAlertForm form = GlassAlertForm.alert,

  /// The look, over the theme's and the defaults.
  final GlassAlertStyle? style,
  super.key,
}) extends StatefulWidget {
  /// Creates the buttons of an alert.
  this;

  @override
  State<GlassAlertActions> createState() => _GlassAlertActionsState();
}

/// The text fields of an alert: one group of 48 point rows, each on its own
/// fill, the group's outer corners round and the joints square, a hairline
/// under every row but the last; the first takes the focus when the group
/// is first built, as UIKit's raises the keyboard.
///
/// UIKit: the text fields of a `UIAlertController`
/// (`addTextField(configurationHandler:)`).
///
/// Fidelity. Measured on the iOS 27.2 simulator (alerts passport, 27.2).
///
/// See also:
///
///  * [GlassAlert], the body it stands in.
///  * [GlassAlertTextField], one field.
class const GlassAlertFields({
  /// The fields, in order.
  required final List<GlassAlertTextField> fields,
  super.key,
}) extends StatelessWidget {
  /// Creates a group of fields.
  this;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, field) in fields.indexed)
        RawGlassTextField(
          controller: field.controller,
          focusNode: field.focusNode,
          autofocus: i == 0,
          obscureText: field.obscureText,
          keyboardType: field.keyboardType,
          textInputAction: field.textInputAction,
          textCapitalization: field.textCapitalization,
          autocorrect: field.autocorrect,
          enableSuggestions: field.enableSuggestions,
          autofillHints: field.autofillHints,
          inputFormatters: field.inputFormatters,
          onChanged: field.onChanged,
          onSubmitted: field.onSubmitted,
          semanticLabel: field.semanticLabel,
          semanticHint: field.placeholder,
          contextMenuBuilder: (context, state) =>
              GlassEditMenu.editableText(editableTextState: state),
          builder: (context, details) => _AlertFieldLook(
            details: details,
            placeholder: field.placeholder,
            first: i == 0,
            last: i == fields.length - 1,
          ),
        ),
    ],
  );
}
