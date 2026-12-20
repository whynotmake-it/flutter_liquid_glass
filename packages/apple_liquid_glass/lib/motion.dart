/// The motion, input and overlays the widgets move by, in one import, for
/// a control or a presentation of the app's own that moves as they do.
///
/// Exports the four motion libraries, each of which can also be imported
/// alone: `motion/animation.dart` (animations, values, clocks and motions
/// as pure classes), `motion/input.dart` (gestures as pure logic),
/// `motion/widgets.dart` (motion and input bound to the widget tree) and
/// `motion/presentation.dart` (overlays). The main import,
/// `apple_liquid_glass.dart`, exports the part an app needs. A test moves a
/// tree on `ManualMotionClock`, from `motion/testing.dart`; the
/// `WidgetTester` checks that a tree moves on it alone are in
/// `apple_liquid_glass_test`.
///
/// ## Why not Flutter's animations
///
/// A native iOS control is interrupted all the time: a finger catches it in
/// flight, drags it, lets it go at some speed and changes its mind. These
/// libraries are built for that.
///
/// - One clock moves everything. Unless given another, every value and
///   motion runs on `MotionClock.instance`, which advances them together in
///   one ordered step of each frame, before build, so every read in a frame
///   answers at one time. After layout the same frame has a resolve phase,
///   where a `MotionResolveHost` places what was just laid out and the values
///   it changes are drawn in that frame. The clock asks for frames only
///   while something moves or waits.
/// - Motion is a function of its time-stamped inputs. A change made in an
///   input handler can start at the input's own stamp (`MotionClock.input`),
///   often a frame or two before the frame that draws it, and a recorded
///   gesture replays exactly without a widget tree.
/// - A spring can be retargeted in mid-flight. The value continues from
///   where it is, at the velocity it has, plus the spring's retarget
///   impulse where it has one. A timing curve starts from where the value
///   is but not at its velocity; an additive one adds to the course still
///   running, a spring's or a simulation's included.
/// - The finger's velocity goes into the spring. While a finger drives a
///   value, `withSpring(..., tracking: true)` moves it on the spring's
///   tracking spring. At the lift, input reports the velocity as UIKit's pan
///   recognizer measures it (`PointerUpInput.velocity`), `Projection` says
///   where that speed would carry the value, and a value that takes it as
///   its own (`MotionValue.velocity`) starts its next spring at that speed.
///
/// ## What it honors
///
/// - `timeDilation`: the app's clock counts frames and input in dilated
///   time. A `ManualMotionClock` moves only as it is told.
/// - `TickerMode`: under a muted one the motion widgets stop following
///   their motion, so what they show keeps nothing on the clock, and a
///   `MotionLayout` or `SliverMotionList` change jumps. Motion time does not
///   pause: shown again, a motion reads where it has got to. A listener the
///   app adds to a value is not muted.
/// - Reduce Motion, through `MotionTraits`: a value moves on its
///   animation's `reduced` alternative where it has one, a spring's, a
///   curve's or a simulation's. In `MotionLayout` and
///   `MotionContentTransition` what enters or leaves only fades. A `Matched`
///   identity that changes owner cross-fades under Prefer Cross-Fade
///   Transitions, which follows Reduce Motion unless set, and otherwise
///   flies on the reduced forms of its policy's animations, or cuts where
///   the center's is immediate. The widgets give their
///   motions the traits of their place (`MotionTraitsOverride.of`). A value
///   no motion owns reads `MotionTraits.platform`, and a `MotionAnimator` the
///   `traits` its holder sets, else the platform's.
///
/// ## `AnimationController` and `Simulation`
///
/// An `AnimationController` runs a progress on a ticker that a `State`
/// provides, and tweens turn the progress into properties. A `MotionValue`
/// holds the property itself, of any type a `MotionConverter` maps to
/// doubles, moves to whatever target it is given next, and needs neither a
/// ticker nor disposal. A `Motion` holds many such parts and the delayed
/// reactions between them on one time cursor. A spring is a Flutter
/// `SpringSimulation` per component, read at the time asked, rather than
/// stepped frame by frame, so it can also say when it will come to rest.
///
/// An app's own `Simulation` drives a value through `MotionSimulation`, as
/// a spring or a curve does: retargeted, reduced and read at any time.
///
/// A `MotionValue` is a `ValueListenable`: widgets such as
/// `MotionTransition` and `MotionDriven` draw it without rebuilding. Where
/// Flutter asks for an `Animation`, as `FadeTransition` does, a progress
/// gives one through `MotionValue.asAnimation`, and a route gets one from
/// `PresentationRoute`, whose status follows the motion while its value
/// stays 1. The app's clock runs on the scheduler's frames, after the
/// frame's tickers and before build, so animations of both kinds can share
/// a screen.
library;

export 'motion/animation.dart';
export 'motion/input.dart';
export 'motion/presentation.dart';
export 'motion/widgets.dart';
