import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A haptic a control plays for an interaction event.
///
/// UIKit: `UIFeedbackGenerator`. SwiftUI: `SensoryFeedback`. Flutter:
/// `HapticFeedback`.
enum MotionHaptic() {
  /// A selection change (UIKit `UISelectionFeedbackGenerator`), throttled
  /// to [selectionMinimumInterval].
  selection,

  /// A light impact (`UIImpactFeedbackGenerator.FeedbackStyle.light`).
  lightImpact,

  /// A medium impact (`UIImpactFeedbackGenerator.FeedbackStyle.medium`).
  mediumImpact,

  /// A heavy impact (`UIImpactFeedbackGenerator.FeedbackStyle.heavy`).
  heavyImpact,

  /// A soft impact (`UIImpactFeedbackGenerator.FeedbackStyle.soft`).
  softImpact,

  /// A rigid impact (`UIImpactFeedbackGenerator.FeedbackStyle.rigid`).
  rigidImpact,

  /// A success notification (`UINotificationFeedbackGenerator` success).
  success,

  /// A warning notification (`UINotificationFeedbackGenerator` warning).
  warning,

  /// An error notification (`UINotificationFeedbackGenerator` error).
  error;

  /// The shortest time, in seconds, between two [selection] haptics that
  /// both play, as UIKit's `UISelectionFeedbackGenerator` throttles them;
  /// one that comes sooner is dropped.
  ///
  /// Measured on the iOS 27.2 simulator (feedback API passport,
  /// "UISelectionFeedbackGenerator").
  static const double selectionMinimumInterval = 0.04;
}

final Expando<_SelectionThrottle> _lastSelectionByClock =
    Expando<_SelectionThrottle>('lastSelectionHaptic');

final class _SelectionThrottle(
  var double clockTime,
  var Duration? frameStamp,
) {}

/// What plays a control's haptics.
///
/// UIKit: the `UIFeedbackGenerator` subclasses, each prepared shortly
/// before it plays. Flutter: `HapticFeedback`.
///
/// A [MotionHapticScope] gives its subtree a player; [FlutterHapticPlayer]
/// plays where none does. A player of the platform's own generators, as
/// `GlassScope` installs, plays soft and rigid impacts in their own styles,
/// impacts at an intensity, and readies its generators when a finger lands.
///
/// See also:
///
///  * [FlutterHapticPlayer], the one on Flutter's channel.
///  * `MotionHapticRecorder`, which records what a test's controls play.
///  * [MotionHapticScope], which gives regions a player.
abstract interface class MotionHapticPlayer() {
  /// A finger landed on a control that plays haptics: readies the
  /// generators a touch most often plays, as UIKit's `prepare()` does, so
  /// the first one plays without the engine's start-up latency.
  void touchBegan();

  /// Readies the generator of [haptic] for a play that comes soon: a
  /// refresh as it shows, a page control as its scrub begins.
  void prepare(MotionHaptic haptic);

  /// Plays [haptic]; an impact at [intensity], from 0 to 1.
  void play(MotionHaptic haptic, {double intensity = 1});
}

/// Plays haptics through Flutter's [HapticFeedback]: soft impacts as light
/// ones, rigid as heavy ones, every impact at full intensity, nothing
/// prepared.
///
/// See also:
///
///  * [MotionHapticPlayer], the interface.
///  * [HapticFeedback], what it plays through.
final class const FlutterHapticPlayer() implements MotionHapticPlayer {
  /// Creates the player.
  this;

  @override
  void touchBegan() {}

  @override
  void prepare(MotionHaptic haptic) {}

  @override
  void play(MotionHaptic haptic, {double intensity = 1}) {
    switch (haptic) {
      case .selection:
        HapticFeedback.selectionClick().ignore();
      case .lightImpact || .softImpact:
        HapticFeedback.lightImpact().ignore();
      case .mediumImpact:
        HapticFeedback.mediumImpact().ignore();
      case .heavyImpact || .rigidImpact:
        HapticFeedback.heavyImpact().ignore();
      case .success:
        HapticFeedback.successNotification().ignore();
      case .warning:
        HapticFeedback.warningNotification().ignore();
      case .error:
        HapticFeedback.errorNotification().ignore();
    }
  }
}

/// Turns the haptics of the input regions below it on or off, and gives
/// them a [player].
///
/// UIKit: the System Haptics setting and `UIFeedbackGenerator`. Flutter:
/// `HapticFeedback`.
///
/// An `InputRegion` or `InputZones` below a scope with [enabled] false
/// plays no feedback, and [MotionHapticPlay.play] plays nothing there. A
/// scope cannot turn haptics back on below one that turned them off. A
/// presentation shown from under it (`showPresentation`) keeps it.
///
/// A player comes in one of two slots, each inherited on its own: an
/// explicit [player] anywhere above wins over the platform's
/// [defaultPlayer], wherever the two stand. An app's player, or a test's
/// `MotionHapticRecorder`, goes in [player], above or below the scope of
/// the platform layer (as `GlassScope` builds) that fills [defaultPlayer].
///
/// [MotionHaptic.selection] is throttled to
/// [MotionHaptic.selectionMinimumInterval].
///
/// See also:
///
///  * [MotionHapticPlayer], what plays.
///  * [MotionHapticPlay], which plays for a control.
class const MotionHapticScope({
  /// The subtree the scope governs.
  required final Widget child,

  /// Whether the regions below play their haptics.
  final bool enabled = true,

  /// What plays the haptics below, or null for the enclosing scope's: an
  /// app's player or a test's recorder. It wins over every
  /// [defaultPlayer], above it or below.
  final MotionHapticPlayer? player,

  /// What plays the haptics below where no scope above names a [player],
  /// or null for the enclosing scope's, [FlutterHapticPlayer] at the top:
  /// the platform's generators, which a platform layer such as
  /// `GlassScope` gives here.
  final MotionHapticPlayer? defaultPlayer,
  super.key,
}) extends StatelessWidget {
  /// Turns the haptics of [child] on or off, played by [player] or
  /// [defaultPlayer] when given.
  this;

  /// Whether haptics are on at [context]: false below any scope that turns them
  /// off, true otherwise.
  ///
  /// Rebuilds [context] when that changes.
  static bool enabledOf(BuildContext context) =>
      _enabledUnder(context.dependOnInheritedWidgetOfExactType<_HapticScope>());

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'enabled',
          value: enabled,
          ifTrue: 'haptics on',
          ifFalse: 'haptics off',
        ),
      )
      ..add(
        DiagnosticsProperty<MotionHapticPlayer>(
          'player',
          player,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<MotionHapticPlayer>(
          'defaultPlayer',
          defaultPlayer,
          defaultValue: null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final parent = context.dependOnInheritedWidgetOfExactType<_HapticScope>();
    return _HapticScope(
      enabled: enabled && _enabledUnder(parent),
      player: player ?? parent?.player,
      defaultPlayer: defaultPlayer ?? parent?.defaultPlayer,
      child: child,
    );
  }
}

/// Plays [haptic] as [MotionHapticPlay.play] does, a selection tick
/// throttled by the time on [clock].
@internal
void playHaptic(
  BuildContext context,
  MotionHaptic haptic, {
  required MotionClock clock,
  double intensity = 1,
}) {
  final player = _playerAt(context);
  if (player == null) return;
  if (haptic == MotionHaptic.selection) {
    final now = clock.now > clock.frameTime ? clock.now : clock.frameTime;
    final frameStamp = clock.ridesBindingFrames
        ? SchedulerBinding.instance.currentSystemFrameTimeStamp
        : null;
    final last = _lastSelectionByClock[clock];
    if (last != null) {
      final clockDelta = now - last.clockTime;
      final frameDelta = frameStamp != null && last.frameStamp != null
          ? (frameStamp - last.frameStamp!).inMicroseconds / 1e6
          : 0.0;
      if (clockDelta >= 0 &&
          frameDelta >= 0 &&
          math.max(clockDelta, frameDelta) <
              MotionHaptic.selectionMinimumInterval) {
        return;
      }
      last
        ..clockTime = now
        ..frameStamp = frameStamp;
    } else {
      _lastSelectionByClock[clock] = _SelectionThrottle(now, frameStamp);
    }
  }
  player.play(haptic, intensity: intensity);
}

/// Readies the haptics of the control at [context] as a finger lands on
/// it, unless a scope there turns haptics off.
@internal
void touchBeganHaptics(BuildContext context) =>
    _playerAt(context)?.touchBegan();

// The player at [context], or null where a scope turns haptics off.
MotionHapticPlayer? _playerAt(BuildContext context) {
  if (!context.mounted) return null;
  final scope = context.getInheritedWidgetOfExactType<_HapticScope>();
  if (!_enabledUnder(scope)) return null;
  return scope?.player ?? scope?.defaultPlayer ?? const FlutterHapticPlayer();
}

bool _enabledUnder(_HapticScope? scope) => scope?.enabled ?? true;

class const _HapticScope({
  required final bool enabled,
  required final MotionHapticPlayer? player,
  required final MotionHapticPlayer? defaultPlayer,
  required super.child,
}) extends InheritedTheme {
  @override
  Widget wrap(BuildContext context, Widget child) => _HapticScope(
    enabled: enabled,
    player: player,
    defaultPlayer: defaultPlayer,
    child: child,
  );

  @override
  bool updateShouldNotify(_HapticScope oldWidget) =>
      enabled != oldWidget.enabled ||
      player != oldWidget.player ||
      defaultPlayer != oldWidget.defaultPlayer;
}

/// Plays a [MotionHaptic] for a control.
///
/// UIKit: `UIFeedbackGenerator`. SwiftUI: `sensoryFeedback`. Flutter:
/// `HapticFeedback`.
///
/// See also:
///
///  * [MotionHapticScope], which turns haptics off or swaps the player.
///  * [HapticFeedback], the Flutter calls.
extension MotionHapticPlay on MotionHaptic {
  /// Plays the haptic for the control at [context], at once.
  ///
  /// This is how a control plays a haptic for something that is not an
  /// event of its interactions: a switch whose shown state flips under the
  /// finger, a slider that reaches its end stop, a wheel that turns to
  /// the next row. The haptics of the interactions' own events go through
  /// `InputRegion.feedback` and `InputZones.feedback`, which play the same
  /// way.
  ///
  /// It plays nothing below a [MotionHapticScope] that turns haptics off.
  /// Otherwise it plays when called, whatever started it: a control that
  /// answers a key or an assistive action with no haptic, as UIKit's
  /// controls do, answers its activation through `feedback`, which plays
  /// only for an event a pointer raised (`InteractionEvent.source`).
  ///
  /// Consecutive [MotionHaptic.selection] calls within
  /// [MotionHaptic.selectionMinimumInterval] are dropped. An impact plays
  /// at [intensity], from 0 to 1, where the scope's player can.
  void play(BuildContext context, {double intensity = 1}) => playHaptic(
    context,
    this,
    clock: MotionClockScope.of(context),
    intensity: intensity,
  );

  /// Readies the haptic's generator at [context] for a play that comes soon,
  /// as a control does at the moment iOS arms its generator: a refresh as
  /// it shows, a page control as its scrub begins.
  void prepare(BuildContext context) => _playerAt(context)?.prepare(this);
}
