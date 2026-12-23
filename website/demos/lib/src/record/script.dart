import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_docs_demos/src/record/touches.dart';

/// The recording of a demo: [steps] played in [seconds] of video that loops,
/// so the last frame should look like the first.
class const Script({
  /// The length of the clip; 0 records the still alone.
  required final double seconds,
  final List<Step> steps = const [],

  /// Whether a dot shows where the finger is.
  final bool touches = true,

  /// The second whose frame is the still, which is also the video's poster.
  final double still = 0,

  /// The seconds at the end of the clip that fade into its first frame, for a
  /// demo that cannot end where it began.
  final double fade = 0,

  /// Sets the demo up ahead of the first frame, such as opening a menu the
  /// clip starts with; the demo settles for a second and a half after it.
  final Future<void> Function(WidgetTester tester)? before,
});

/// Plays a script's steps frame by frame at [fps].
class Player(final WidgetTester tester, final Script script, final int fps) {
  final touches = TouchMarks();
  final _held = <Step, _Hold>{};

  int frameAt(double seconds) => (seconds * fps).round();

  /// The time of a touch now, on the scale of the frames' time stamps: the
  /// speed a finger lets go at comes from it.
  Duration get touchTime => Duration(
    microseconds: tester.binding.clock.now().microsecondsSinceEpoch,
  );

  /// Plays what falls on [frame], ahead of its pump.
  Future<void> play(int frame) async {
    touches.now = frame / fps;
    for (final step in script.steps) {
      await step.play(this, frame);
    }
  }
}

class _Hold(
  final TestGesture gesture,
  final int pointer,
  final Offset from,
  final Offset path,
);

/// A step of a script, from [start] to [end] seconds.
sealed class const Step(final double start, final double end) {
  Future<void> play(Player player, int frame);
}

/// Puts a finger down on the first [target] at [start], holds it for [lift]
/// seconds, moves it by [by] or onto the center of [to] until [end], and
/// lifts it.
class const Drag(
  super.start,
  super.end,
  final Finder target, {
  final Offset by = Offset.zero,
  final Finder? to,

  /// Where on the target the finger lands, as an alignment in its box.
  final Alignment at = Alignment.center,

  /// The seconds the finger rests before it moves.
  final double lift = 0.15,

  /// How the finger moves; one that ends fast lets go in a flick.
  final Curve curve = Curves.easeInOut,
}) extends Step {
  static var _pointers = 1;

  @override
  Future<void> play(Player player, int frame) async {
    final tester = player.tester;
    if (frame == player.frameAt(start)) {
      final from = at.withinRect(tester.getRect(_one(target)));
      final onto = to;
      final pointer = _pointers++;
      final gesture = await tester.createGesture(pointer: pointer);
      await gesture.down(from, timeStamp: player.touchTime);
      player._held[this] = _Hold(
        gesture,
        pointer,
        from,
        onto == null ? by : tester.getCenter(_one(onto)) - from,
      );
      player.touches.down(pointer, from);
    }
    final hold = player._held[this];
    if (hold == null) return;
    final moveStart = player.frameAt(start + lift);
    final last = player.frameAt(end);
    if (frame > moveStart && hold.path != Offset.zero) {
      final done = ((frame - moveStart) / (last - moveStart)).clamp(0.0, 1.0);
      final at = hold.from + hold.path * curve.transform(done);
      await hold.gesture.moveTo(at, timeStamp: player.touchTime);
      player.touches.move(hold.pointer, at);
    }
    if (frame == last) {
      await hold.gesture.up(timeStamp: player.touchTime);
      player.touches.up(hold.pointer);
      player._held.remove(this);
    }
  }

  Finder _one(Finder finder) {
    if (finder.evaluate().isEmpty) {
      throw StateError('Nothing at $start s: $finder');
    }
    return finder.first;
  }
}

/// A quick tap on the first [target] at [start].
class const Tap(double start, Finder target, {super.at}) extends Drag {
  this : super(start, start + 0.12, target, lift: 0.12);
}

/// Holds the first [target] still from [start] to [end].
class const Press(super.start, super.end, super.target, {super.at})
    extends Drag;

/// Runs [run] once at [start].
class const Do(
  double start,
  final FutureOr<void> Function(WidgetTester tester) run,
) extends Step {
  this : super(start, start);

  @override
  Future<void> play(Player player, int frame) async {
    if (frame == player.frameAt(start)) await run(player.tester);
  }
}

/// Types [text] into the focused field a character at a time from [start],
/// done by [end]; an empty [text] clears it.
class const Type(super.start, super.end, final String text) extends Step {
  @override
  Future<void> play(Player player, int frame) async {
    final first = player.frameAt(start);
    final last = player.frameAt(end);
    if (frame < first || frame > last) return;
    int typed(int frame) => last == first
        ? text.length
        : (text.length * (frame - first) / (last - first)).floor();
    final now = typed(frame);
    if (frame != first && now == typed(frame - 1)) return;
    player.tester.testTextInput.enterText(text.substring(0, now));
  }
}
