import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/follow.dart';
import 'package:apple_liquid_glass/src/motion/widgets/inherited_theme_chain.dart';
import 'package:apple_liquid_glass/src/motion/widgets/wasted_frames.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show Motion;

/// Holds [motion] on its clock while this widget is in the tree, so the
/// clock steps it whenever it moves, and gives it the motion preferences
/// of its place ([MotionTraitsOverride.of]).
///
/// Under a muted `TickerMode` the scope mutes the motion, as the ticker of
/// an `AnimationController` is muted: the clock no longer steps it, whoever
/// listens to it, unless another scope holds it. What a command moves it to
/// its listeners still hear. Nothing is lost, because a motion is a function
/// of its commands: shown again, it reads where it would be.
///
/// See also:
///
///  * `Motion`, what it holds.
///  * [MotionClockScope], which gives a subtree its clock.
///  * [MotionTraitsOverride], which gives it motion preferences.
class const MotionScope({
  /// The motion held.
  required final Motion motion,

  /// The subtree that shows the motion.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Holds [motion] for [child].
  this;

  @override
  State<MotionScope> createState() => _MotionScopeState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Motion>('motion', motion));
  }
}

class _MotionScopeState() extends State<MotionScope> {
  Motion? _motion;
  bool _follows = true;
  DebugUnseenSteps? _debugSteps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(MotionScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final motion = widget.motion;
    motion.traits = MotionTraitsOverride.of(context);
    final follows = followsMotion(context);
    if (identical(motion, _motion) && follows == _follows) return;
    _letGo();
    _motion = motion;
    _follows = follows;
    follows ? motion.retain() : motion.mute();
    assert(() {
      if (follows) {
        _debugSteps = DebugUnseenSteps(context, motion);
        motion.hold(_debugSteps!.stepped);
      }
      return true;
    }(), 'hears the steps in debug only');
  }

  void _letGo() {
    assert(() {
      if (_debugSteps case final steps?) _motion!.release(steps.stepped);
      _debugSteps = null;
      return true;
    }(), 'hears the steps in debug only');
    _follows ? _motion?.unretain() : _motion?.unmute();
  }

  @override
  void dispose() {
    _letGo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Gives the motions under it these motion preferences instead of the
/// platform's.
///
/// A preference left null is the enclosing override's, else the platform's,
/// so an override can force Reduce Motion and keep the person's Prefer
/// Cross-Fade Transitions setting. A presentation shown from under it
/// (`showPresentation`) keeps every override between it and its navigator,
/// in its motion and its content, and follows the ones above the navigator
/// as they change.
///
/// SwiftUI: `.environment(\.accessibilityReduceMotion, ...)`. Flutter: a
/// `MediaQuery` that sets `disableAnimations`, which only adds to the
/// platform's preference.
///
/// See also:
///
///  * `MotionTraits`, the preferences.
///  * [MotionPlatformTraits], for what Flutter does not report.
///  * [MotionScope], which hands them to a motion.
class const MotionTraitsOverride({
  /// The subtree the preferences apply to.
  required final Widget child,

  /// Whether the motions below move on their animations' Reduce Motion
  /// alternatives, or null to keep the enclosing preference.
  final bool? reduceMotion,

  /// Prefer Cross-Fade Transitions for the motions below, which counts only
  /// under Reduce Motion, or null to keep the enclosing setting, else what a
  /// [MotionPlatformTraits] reports.
  final bool? prefersCrossFade,
  super.key,
}) extends StatefulWidget {
  /// Gives the preferences it sets to the motions in [child].
  this;

  /// The preferences at [context]: each the nearest override's that sets it,
  /// else what the nearest [MotionPlatformTraits] reports, with
  /// `MediaQuery.disableAnimations` counted as Reduce Motion.
  ///
  /// Without a report it reads the platform once, so a change of the
  /// person's setting reaches it only when something else rebuilds it.
  static MotionTraits of(BuildContext context) {
    final override = context
        .dependOnInheritedWidgetOfExactType<_TraitsOverrideScope>();
    final report = context
        .dependOnInheritedWidgetOfExactType<_PlatformTraitsScope>();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final reported = report == null
        ? MotionTraits.platform(disableAnimations: disableAnimations)
        : MotionTraits(
            reduceMotion: report.reduceMotion || disableAnimations,
            prefersCrossFade: report.prefersCrossFade,
          );
    return reported.copyWith(
      reduceMotion: override?.reduceMotion,
      prefersCrossFade: override?.prefersCrossFade ?? report?.prefersCrossFade,
    );
  }

  @override
  State<MotionTraitsOverride> createState() => _MotionTraitsOverrideState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<bool>(
          'reduceMotion',
          reduceMotion,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'prefersCrossFade',
          prefersCrossFade,
          defaultValue: null,
        ),
      );
  }
}

typedef _TraitsOverride = ({bool? reduceMotion, bool? prefersCrossFade});

class _MotionTraitsOverrideState() extends State<MotionTraitsOverride> {
  @override
  Widget build(BuildContext context) {
    final outer = context
        .dependOnInheritedWidgetOfExactType<_TraitsOverrideScope>();
    return _TraitsOverrideScope(
      chain: InheritedThemeChain(
        owner: this,
        value: (
          reduceMotion: widget.reduceMotion,
          prefersCrossFade: widget.prefersCrossFade,
        ),
        outer: outer?.chain,
      ),
      reduceMotion: widget.reduceMotion ?? outer?.reduceMotion,
      prefersCrossFade: widget.prefersCrossFade ?? outer?.prefersCrossFade,
      child: widget.child,
    );
  }
}

class const _TraitsOverrideScope({
  required final InheritedThemeChain<_TraitsOverride> chain,
  required final bool? reduceMotion,
  required final bool? prefersCrossFade,
  required super.child,
}) extends InheritedTheme {
  @override
  Widget wrap(BuildContext context, Widget child) => chain.wrap(
    child,
    seen: context.getInheritedWidgetOfExactType<_TraitsOverrideScope>()?.chain,
    builder: (set, child) => MotionTraitsOverride(
      reduceMotion: set.reduceMotion,
      prefersCrossFade: set.prefersCrossFade,
      child: child,
    ),
  );

  @override
  bool updateShouldNotify(_TraitsOverrideScope oldWidget) =>
      reduceMotion != oldWidget.reduceMotion ||
      prefersCrossFade != oldWidget.prefersCrossFade ||
      chain != oldWidget.chain;
}

/// Reports to [MotionTraitsOverride.of] below it the motion preferences of
/// the platform, with what Flutter does not report: Reduce Motion where the
/// embedder does not send it, and Prefer Cross-Fade Transitions
/// ([MotionTraits.prefersCrossFade]).
///
/// It reads Flutter's own report and reads it again when the person changes
/// an accessibility setting, so the motions below follow a change while they
/// run. A report only adds to what Flutter reports: [reduceMotion] false
/// keeps Flutter's Reduce Motion, and `MediaQuery.disableAnimations` still
/// counts. A null field keeps the enclosing report.
///
/// A host that reads the platform puts one around its app, as
/// `GlassPlatformScope` does; an app on the motion libraries alone puts one
/// with no fields around its app, so its motions follow the setting live. A
/// [MotionTraitsOverride] sets preferences for a subtree.
///
/// See also:
///
///  * [MotionTraitsOverride], which reads the report.
///  * `MotionTraits.platform`, Flutter's report.
class const MotionPlatformTraits({
  /// The subtree the report applies to.
  required final Widget child,

  /// Whether the platform has Reduce Motion on where Flutter does not report
  /// it; false where the host read nothing.
  final bool reduceMotion = false,

  /// Prefer Cross-Fade Transitions as the platform reports it, or null where
  /// it reported nothing.
  final bool? prefersCrossFade,
  super.key,
}) extends StatefulWidget {
  /// Reports [reduceMotion] and [prefersCrossFade] with Flutter's report to
  /// [child].
  this;

  @override
  State<MotionPlatformTraits> createState() => _MotionPlatformTraitsState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'reduceMotion',
          value: reduceMotion,
          ifTrue: 'reduce motion',
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'prefersCrossFade',
          prefersCrossFade,
          defaultValue: null,
        ),
      );
  }
}

class _MotionPlatformTraitsState()
    extends State<MotionPlatformTraits>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = context
        .dependOnInheritedWidgetOfExactType<_PlatformTraitsScope>();
    final flutter = outer == null
        ? MotionTraits.platform(
            features: WidgetsBinding
                .instance
                .platformDispatcher
                .accessibilityFeatures,
          )
        : null;
    return _PlatformTraitsScope(
      reduceMotion:
          (outer?.reduceMotion ?? flutter!.reduceMotion) || widget.reduceMotion,
      prefersCrossFade:
          widget.prefersCrossFade ??
          outer?.prefersCrossFade ??
          switch (flutter) {
            MotionTraits(reduceMotion: true, :final prefersCrossFade) =>
              prefersCrossFade,
            _ => null,
          },
      child: widget.child,
    );
  }
}

class const _PlatformTraitsScope({
  required final bool reduceMotion,
  required final bool? prefersCrossFade,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_PlatformTraitsScope oldWidget) =>
      reduceMotion != oldWidget.reduceMotion ||
      prefersCrossFade != oldWidget.prefersCrossFade;
}

/// Gives the widgets under it the clock their motions run on.
///
/// A widget that makes motions or values reads the clock here once, when
/// it makes them, passes it to them (`Motion(clock: ...)`,
/// `MotionValue(..., clock: ...)`) and takes the time of its commands from
/// it (`clock.now`), also before it owns a motion. Without a scope the
/// clock is [MotionClock.instance]. A test or a replay drives a subtree on
/// a clock of its own, such as a `ManualMotionClock`, by putting it here.
/// Motions already made keep their clock when the scope's clock changes.
/// What a build makes takes the new clock at its next build: a `Matched`'s
/// flight, a `MotionDriven`'s chain. An input region takes it at its next
/// touch. A presentation shown from under it (`showPresentation`) runs
/// on it, its content too.
///
/// Flutter: the `vsync` a `State` hands its `AnimationController`s, for a
/// whole subtree at once.
///
/// See also:
///
///  * `MotionClock`, what it gives.
///  * `ManualMotionClock`, a clock a test moves.
///  * [MotionScope], which holds a motion on its clock.
class const MotionClockScope({
  /// The clock the motions below run on.
  required final MotionClock clock,
  required super.child,
  super.key,
}) extends InheritedTheme {
  /// Gives [clock] to the widgets in [child].
  this;

  /// The clock at [context]: the nearest scope's, else
  /// [MotionClock.instance].
  ///
  /// It makes no dependency, so a state may read it in `initState` and in
  /// its listeners.
  static MotionClock of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MotionClockScope>()?.clock ??
      MotionClock.instance;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      MotionClockScope(clock: clock, child: child);

  @override
  bool updateShouldNotify(MotionClockScope oldWidget) => false;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<MotionClock>('clock', clock));
  }
}
