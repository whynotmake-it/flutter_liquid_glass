import 'dart:collection';

import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/widgets/haptics.dart';
import 'package:flutter/foundation.dart';

/// Which of a [MotionHapticPlayer]'s calls a [MotionHapticEvent] records.
enum MotionHapticCall() {
  /// [MotionHapticPlayer.touchBegan]: a finger landed on a control.
  touchBegan,

  /// [MotionHapticPlayer.prepare]: a control readied a haptic's generator.
  prepare,

  /// [MotionHapticPlayer.play]: a control played a haptic.
  play,
}

/// One call a [MotionHapticRecorder] received.
@immutable
final class const MotionHapticEvent({
  /// Which call it was.
  required final MotionHapticCall call,

  /// The haptic readied or played; null for
  /// [MotionHapticCall.touchBegan].
  final MotionHaptic? haptic,

  /// The intensity of a play, from 0 to 1; 1 for the other calls.
  final double intensity = 1,

  /// The time on the recorder's clock when the call came, in seconds, or
  /// null for a recorder without a clock.
  final double? time,
}) {
  /// Records one call.
  this;

  @override
  bool operator ==(Object other) =>
      other is MotionHapticEvent &&
      other.call == call &&
      other.haptic == haptic &&
      other.intensity == intensity &&
      other.time == time;

  @override
  int get hashCode => Object.hash(call, haptic, intensity, time);

  @override
  String toString() => [
    'MotionHapticEvent(${call.name}',
    if (haptic case final haptic?) ', ${haptic.name}',
    if (intensity != 1) ', intensity $intensity',
    if (time case final time?) ', at $time',
    ')',
  ].join();
}

/// A [MotionHapticPlayer] that plays nothing and records each call it
/// receives, in order: what a test checks its controls play.
///
/// Flutter's channel shows a soft impact as a light one, a rigid as a heavy
/// one, and no intensity, preparation or touch; the recorder shows each.
///
/// Give it as a [MotionHapticScope]'s `player`, above or below the scope of
/// a platform layer such as `GlassScope`: an explicit player wins over the
/// platform's.
///
/// ```dart
/// final haptics = MotionHapticRecorder();
/// await tester.pumpWidget(
///   MotionHapticScope(player: haptics, child: const MyApp()),
/// );
/// await tester.tap(find.byKey(const Key('alarm')));
/// expect(haptics.played, [MotionHaptic.selection]);
/// ```
final class MotionHapticRecorder({
  /// The clock whose time each event records, or null for none.
  final MotionClock? clock,
}) implements MotionHapticPlayer {
  /// Creates a recorder with no events.
  this;

  final _events = <MotionHapticEvent>[];

  /// Each call received since the recorder was made or last cleared, in
  /// call order.
  List<MotionHapticEvent> get events => UnmodifiableListView(_events);

  /// The haptics of the [MotionHapticCall.play] calls among [events], in
  /// order.
  List<MotionHaptic> get played => [
    for (final event in _events)
      if (event.call == MotionHapticCall.play) event.haptic!,
  ];

  /// Forgets every event.
  void clear() => _events.clear();

  @override
  void touchBegan() => _events.add(
    MotionHapticEvent(call: MotionHapticCall.touchBegan, time: clock?.now),
  );

  @override
  void prepare(MotionHaptic haptic) => _events.add(
    MotionHapticEvent(
      call: MotionHapticCall.prepare,
      haptic: haptic,
      time: clock?.now,
    ),
  );

  @override
  void play(MotionHaptic haptic, {double intensity = 1}) => _events.add(
    MotionHapticEvent(
      call: MotionHapticCall.play,
      haptic: haptic,
      intensity: intensity,
      time: clock?.now,
    ),
  );
}
