import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/widgets/visible_ticker_mode.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Whether a debug build prints, once for each control and each motion, that
/// its frames do work that shows nothing, with what to change.
///
/// Such a screen looks right, and it warms a phone and empties its battery.
/// Two causes are named:
///
///  * A control whose value changes under a finger, such as a slider, where
///    each change builds many other controls again: the `setState` in its
///    `onChanged` stands far above what shows the value.
///  * A motion a `MotionScope` holds that runs on by itself where nothing of
///    it is on the screen, such as a loop in a row a list keeps past its
///    edge.
///
/// `GlassFrameWorkTester` of `apple_liquid_glass_test` finds both in a widget
/// test, and the animations of Flutter that run unseen too.
bool debugWarnWastedFrames = true;

/// How many frames a control builds too much in before it is named.
@internal
const wastedFramesWarned = 60;

/// How long, in seconds of its clock, a motion runs on unseen before it is
/// named: longer than a spring that leaves the screen takes to rest.
@internal
const wastedSeconds = 3;

/// How many other controls a change builds again before it counts as built
/// from too far above.
@internal
const wastedRebuilds = 8;

const _silence = 'Set debugWarnWastedFrames to false to silence this.';

/// Hears which controls are built again in the frame in which another tells
/// its app a new value.
@internal
abstract final class DebugRebuilds() {
  static final _told = <State>{};
  static final _built = <State>{};
  static final _frames = Expando<int>('frames that built too much');

  /// [control] tells its app a new value.
  static void told(State control) {
    if (!debugWarnWastedFrames || !_told.add(control) || _told.length > 1) {
      return;
    }
    // After the frame: a report, and a reset of what the frame counted.
    SchedulerBinding.instance.addPostFrameCallback((_) => _endFrame());
  }

  /// The parent of [control] built it again.
  static void built(State control) {
    if (_told.isNotEmpty) _built.add(control);
  }

  static void _endFrame() {
    for (final control in _told) {
      final others = _built.length - (_built.contains(control) ? 1 : 0);
      if (!control.mounted || others < wastedRebuilds) continue;
      final frames = _frames[control] = (_frames[control] ?? 0) + 1;
      if (frames == wastedFramesWarned) _warn(control, others);
    }
    _told.clear();
    _built.clear();
  }

  static void _warn(State control, int others) {
    final kinds = <String, int>{};
    for (final other in _built) {
      if (identical(other, control)) continue;
      kinds.update(
        '${other.widget.runtimeType}',
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final most = [
      for (final MapEntry(:key, :value)
          in (kinds.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .take(4))
        '$value x $key',
    ];
    debugPrint(
      'apple_liquid_glass: ${_chainOf(control.context)} has told the app a new '
      'value in $wastedFramesWarned frames, and each built $others other '
      'controls again (${most.join(', ')}). The setState in its onChanged '
      'stands above them all, so a finger on it builds the page in every '
      'frame. Keep the value in a ValueNotifier, with the control and what '
      'shows the value each in a ValueListenableBuilder, or in a widget of '
      'their own. $_silence',
    );
  }
}

/// Hears the steps of a motion the `MotionScope` of a context holds, and names
/// one that steps on by itself for [wastedSeconds] while nothing of the scope
/// is on the screen.
@internal
final class DebugUnseenSteps(
  final BuildContext _context,
  final Motion _motion,
) {
  int _commands = 0;
  double? _unseenFrom;
  bool _looks = false;
  bool _warned = false;

  /// The motion stepped or took a command.
  void stepped() {
    if (!debugWarnWastedFrames || _looks || _warned) return;
    _looks = true;
    // After the frame: a motion steps in any phase of one, and what shows is
    // known once its scene is composed.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _looks = false;
      if (_context.mounted) _look();
    });
  }

  void _look() {
    // What a finger or another motion drives stops with it, and a motion at
    // rest asks for nothing.
    final commands = _motion.debugCommands;
    final driven = commands != _commands;
    _commands = commands;
    final shows = _context.findRenderObject();
    if (driven ||
        shows == null ||
        _motion.isSettled ||
        debugIsOnScreen(shows)) {
      _unseenFrom = null;
      return;
    }
    final now = _motion.clock.now;
    final from = _unseenFrom ??= now;
    if (now - from < wastedSeconds) return;
    _warned = true;
    debugPrint(
      'apple_liquid_glass: the ${_motion.runtimeType} of '
      '${_chainOf(_context)} has run for $wastedSeconds s while nothing of it '
      'was on the screen, and each of its steps asked for a frame of the whole '
      'app. Put the widget that holds it in a VisibleTickerMode. $_silence',
    );
  }
}

String _chainOf(BuildContext context) =>
    (context as Element).debugGetCreatorChain(5);
