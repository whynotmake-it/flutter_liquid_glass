/// What tests of motion need: `ManualMotionClock`, a clock that moves only
/// when told to, so a test steps a motion frame by frame and replays it
/// exactly; `MotionHapticRecorder`, a haptic player that records what a
/// test's controls play; and `debugDrawnClocks`, the clocks a box draws its
/// child from. It exports the types they name (`MotionClock`,
/// `MotionHaptic`, `MotionHapticPlayer`) with them.
///
/// It does not import `flutter_test`; `apple_liquid_glass_test` re-exports
/// it beside the checks of a widget tree that moves on it.
library;

export '../src/motion/animation/clock.dart' show ManualMotionClock, MotionClock;
export '../src/motion/widgets/drawn.dart' show debugDrawnClocks;
export '../src/motion/widgets/haptic_recorder.dart'
    show MotionHapticCall, MotionHapticEvent, MotionHapticRecorder;
export '../src/motion/widgets/haptics.dart'
    show MotionHaptic, MotionHapticPlayer;
