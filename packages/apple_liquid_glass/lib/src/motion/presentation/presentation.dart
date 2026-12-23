import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/motion/presentation/dismiss.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart'
    show MotionClock, MotionTraits;
export 'package:apple_liquid_glass/motion/widgets.dart' show MotionSource;

/// Where and how big a presentation may be, read from the place it shows
/// in when it commits.
///
/// See also:
///
///  * [Presentation], which is built for it.
///  * [MediaQueryData], the Flutter facts about a place.
@immutable
final class const PresentationEnvironment({
  /// The clock the presentation's motion runs on: give it to the motion
  /// (`Motion(clock: ...)`); the commit asserts it.
  required final MotionClock clock,

  /// The commit's time: the stamp of the input that presented it.
  required final double time,

  /// The size of the place the presentation shows in.
  required final Size bounds,

  /// The motion preferences there, which the commit gives the motion before
  /// it opens.
  required final MotionTraits traits,
}) {
  /// Describes the place a presentation commits into.
  this;

  /// The environment of [context] now: on the clock of the motions there
  /// (`MotionClockScope`), at its time.
  factory PresentationEnvironment.of(BuildContext context) {
    final clock = MotionClockScope.of(context);
    return PresentationEnvironment(
      clock: clock,
      time: clock.now,
      bounds: MediaQuery.maybeSizeOf(context) ?? Size.zero,
      traits: MotionTraitsOverride.of(context),
    );
  }
}

/// A presentation: the motion it plays and the content over it.
///
/// One description runs in a route (`PresentationRoute`,
/// `PresentationPageRoute`) or a portal (`PresentationPortal`, for a touch that
/// must not be cancelled).
///
/// The shell commands the motion as [Presented] says. A motion that starts
/// leaving on its own dismisses the presentation programmatically; its
/// [Presented.leave] then answers true for the leave already under way.
/// The shell draws the [dim], owns the barrier, Back, Escape, focus and the
/// screen reader's dismiss, and holds the [source] while it shows; a
/// [Sourced] motion hears where the source is in every frame.
///
/// ```dart
/// final alert = Presentation<bool, AlertMotion>(
///   motion: (environment) => AlertMotion(),
///   builder: (context, motion) => AlertCard(motion: motion),
///   dismiss: DismissPolicy.allButOutside,
///   dim: (motion) => 0.2 * motion.dimming,
/// );
/// showPresentation(context, PresentationRoute(presentation: alert));
/// ```
///
/// See also:
///
///  * `PresentationRoute`, which runs it in a route.
///  * `PresentationPortal`, which runs it without one.
///  * `Presented`, what its motion implements.
@immutable
final class const Presentation<T, M extends Presented>({
  /// Makes the motion at the commit on the environment's clock, or hands
  /// over one on that clock the caller keeps for longer (a menu's lives
  /// with its anchor).
  required final M Function(PresentationEnvironment environment) motion,

  /// Builds the content over [motion].
  required final Widget Function(BuildContext context, M motion) builder,

  /// What the presentation grows out of, hidden while it shows.
  final MotionSource? source,

  /// Which user dismissals go through.
  final DismissPolicy dismiss = DismissPolicy.all,

  /// The opacity of the dim behind the content, 0 to 1; none when null.
  final double Function(M motion)? dim,

  /// The color of the dim at opacity 1, black by default.
  final Color dimColor = const Color(0xFF000000),

  /// Whether the presentation is modal now, so its barrier absorbs taps; always
  /// when null.
  ///
  /// In a route the barrier also hides what is below from screen readers; a
  /// `PresentationPortal`'s does not.
  final bool Function(M motion)? modal,

  /// What a dismissal without a result completes with: an alert's cancel
  /// action, whose handler runs when the alert goes without a choice.
  final T? dismissResult,

  /// Called when [dismiss] or a `PopScope` refused a dismissal.
  final void Function(DismissTrigger trigger)? onVeto,

  /// Called once the presentation has gone, with what it completed with, as
  /// UIKit calls a dismissal's completion: an alert runs the chosen
  /// action's handler here.
  final void Function(T? result)? onDismissed,

  /// The name screen readers announce for the content.
  ///
  /// The content's root is a route of its own to screen readers
  /// (`SemanticsProperties.scopesRoute`); with a label it also names it
  /// (`namesRoute`), and screen readers announce the label when the
  /// presentation opens. Without one, VoiceOver plays its sound and
  /// TalkBack says nothing, as for a route.
  final String? semanticsLabel,

  /// What screen readers call the barrier behind the content while the
  /// presentation is modal and an outside tap may dismiss it, such as "Dismiss
  /// menu"; the barrier then offers that dismissal and comes after the content
  /// in the reading order.
  ///
  /// Without a label, or where the platform does not dismiss through a barrier
  /// (Linux, Windows, Fuchsia), the barrier is silent. In a route it hides what
  /// is below from screen readers either way. The presentation has no words of
  /// its own: pass the app's localized string, as `ModalRoute.barrierLabel`
  /// takes one.
  final String? barrierLabel,

  /// The presentation's own node, which has the focus when nothing inside it
  /// does, so Escape reaches the presentation.
  ///
  /// Without one, the presentation makes its node and wraps the content in it.
  /// A content whose actions must answer the keys first gives one and attaches
  /// it itself, inside those actions; like the node the presentation makes, it
  /// skips traversal.
  final FocusNode? focusNode,

  /// The node that takes the focus when the presentation opens, keyboard or
  /// not, such as the field of a sheet that asks for a name.
  ///
  /// Without one, the first focusable node of the content takes it while the
  /// keyboard is in use (a key went down since the last pointer did) and the
  /// presentation's [focusNode] otherwise, so a touch never brings up the
  /// keyboard for a field it did not tap and a click lights no focus ring.
  final FocusNode? initialFocus,

  /// What the content is to assistive technology: `SemanticsRole.dialog`,
  /// `SemanticsRole.alertDialog` or `SemanticsRole.menu` (whose children
  /// then must be menu items), set on the content's root; none when null.
  final SemanticsRole? semanticsRole,

  /// Whether the presentation goes, as a menu of `RawMenuAnchor` does, when the
  /// nearest scrollable around where it was shown from starts to scroll: around
  /// a portal's anchor, or around the context a route was shown from with
  /// `showPresentation` (a route pushed otherwise has none).
  ///
  /// The dismissal is a [DismissTrigger.scroll] through [dismiss]; scrolls
  /// inside the content do not count.
  final bool dismissesOnScroll = false,

  /// Whether a tap outside the content dismisses the presentation while it is
  /// not modal, as a tap outside a `RawMenuAnchor`'s menu closes it; the tap
  /// still reaches what it lands on.
  ///
  /// A portal's anchor counts as inside. While the presentation is modal its
  /// barrier takes every tap outside instead. The dismissal is a
  /// [DismissTrigger.outsideTap] through [dismiss].
  final bool dismissesOnOutsideTap = false,
}) {
  /// Describes a presentation.
  this;

  // The calls below take the motion as a Presented and the result as an
  // Object?, so a shell holding a Presentation<Object?, Presented> calls
  // the functions of a Presentation<T, M> without a covariance error.

  Presented _create(PresentationEnvironment environment) => motion(environment);

  Widget _build(BuildContext context, Presented motion) =>
      builder(context, motion as M);

  MotionSelection<double>? _dimOf(Presented motion) {
    final dim = this.dim;
    if (dim == null) return null;
    return motion.select((m) => dim(m as M).clamp(0.0, 1.0));
  }

  bool get _changesModality => modal != null;

  bool _modalOf(Presented motion) => modal?.call(motion as M) ?? true;

  void _dismissed(Object? result) => onDismissed?.call(result as T?);

  Object? _resultOf(Object? popped) => popped ?? dismissResult;
}

/// Internal helpers for shells presenting a [Presentation].
@internal
extension PresentationInternal on Presentation<Object?, Presented> {
  Presented create(PresentationEnvironment environment) => _create(environment);
  Widget build(BuildContext context, Presented motion) =>
      _build(context, motion);
  MotionSelection<double>? dimOf(Presented motion) => _dimOf(motion);
  bool get changesModality => _changesModality;
  bool modalOf(Presented motion) => _modalOf(motion);
  void dismissed(Object? result) => _dismissed(result);
  Object? resultOf(Object? popped) => _resultOf(popped);
}

/// The content's hold on its shell: how the content of a presentation
/// dismisses it, asks whether a dismissal would go through, shows what is
/// below while a gesture of its own moves it, and learns that it closes.
///
/// The content finds it with [PresentationHandle.of]. UIKit: a presented
/// view controller's `dismiss(animated:)` and its interactive dismissal.
/// Flutter: `Navigator.maybePop` with `ModalRoute.of`.
///
/// See also:
///
///  * [Presentation], whose content holds it.
///  * `PresentationRoute`, the route shell.
///  * `PresentationPortalController`, which presents without a route.
abstract interface class PresentationHandle() {
  /// The handle of the presentation around [context], or null where
  /// [context] is not inside a presentation's content.
  static PresentationHandle? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PresentationHandleScope>()
      ?.handle;

  /// The handle of the presentation around [context].
  ///
  /// Throws where [context] is not inside a presentation's content;
  /// [maybeOf] answers null there.
  static PresentationHandle of(BuildContext context) {
    final handle = maybeOf(context);
    if (handle == null) {
      throw FlutterError.fromParts([
        ErrorSummary('PresentationHandle.of() found no presentation.'),
        ErrorDescription(
          'No content a Presentation builds is around the context given: '
          '$context',
        ),
        ErrorHint(
          'Call it from inside the content of a Presentation, or call '
          'PresentationHandle.maybeOf() where the widget may also stand '
          'outside one.',
        ),
      ]);
    }
    return handle;
  }

  /// Dismisses the presentation for [trigger] with [result].
  ///
  /// Unless [trigger] is programmatic it goes through the policy and, in a
  /// route, the content's `PopScope`s.
  void dismiss(DismissTrigger trigger, [Object? result]);

  /// Whether a dismissal by [trigger] would go through now: a sheet asks
  /// before a drag whether the drag may take it away.
  bool canDismiss(DismissTrigger trigger);

  /// Shows what is below while a gesture of the content moves it toward
  /// its dismissal; [endInteraction] ends it.
  void beginInteraction();

  /// Ends what [beginInteraction] began.
  void endInteraction();

  /// Whether the presentation was dismissed and its content closes; read
  /// at each touch, as a dismissal can start in any phase of a frame.
  bool get isDismissing;

  /// [isDismissing], updated before the next frame builds: the content
  /// takes no new touch from then on.
  ValueListenable<bool> get dismissing;
}

/// Puts a presentation's [handle] over its content, where
/// [PresentationHandle.of] finds it.
@internal
class const PresentationHandleScope({
  /// The content's hold on its shell.
  required final PresentationHandle handle,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Puts [handle] over [child].
  this;

  @override
  bool updateShouldNotify(PresentationHandleScope oldWidget) =>
      !identical(handle, oldWidget.handle);
}
