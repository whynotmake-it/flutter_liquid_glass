/// The motion kernel: animations, values that move on them, the clock they
/// move by, and motions written as pure classes.
///
/// For the author of motion: a control's law, a presentation's or any
/// other is a `Motion` (a tree of parts such as `MotionLoop`, `MotionRect`,
/// `Presence` and `LayoutMotion`, which laws such as `Ramp`, `RubberBand`
/// and `Projection` compute with) that replays a recorded gesture exactly,
/// without a widget tree. A `MotionAnimation` is a `Spring`, which takes
/// both UIKit forms and knows when it comes to rest, a `TimingCurve` or a
/// `MotionSimulation` around an app's own `Simulation`; `MotionValue`
/// moves on any of them. `withAnimation` says how the changes made inside
/// it move, with `withSpring` and `withoutAnimation` for its two common
/// cases, and `withTransaction` what else they carry to layout;
/// `MotionSelection` derives values; the clock says when frames happen.
///
/// It promises that motion is a function of its time-stamped inputs: every
/// command takes the time it happens at and every read answers at the
/// motion's time. A retarget on a spring keeps position and velocity, so an
/// interruption never jumps. At rest it asks for no frames. Reduce Motion
/// reaches every motion through one channel, `Motion.traits`; a value no
/// motion owns reads `MotionTraits.platform`, and `MotionAnimator` the
/// `traits` its holder sets, else the platform's.
/// `MotionAnimator` mirrors UIKit's property animator, so its commands take
/// their time as an optional `at:`.
///
/// It never imports widgets or rendering, and never decides what is drawn.
library;

export '../src/motion/animation/animation.dart'
    show MotionAnimation, MotionSimulation, Spring, TimingCurve;
export '../src/motion/animation/animator.dart'
    show MotionAnimator, MotionAnimatorPosition, MotionAnimatorState;
export '../src/motion/animation/caret_blink.dart' show CaretBlinkMotion;
export '../src/motion/animation/clock.dart' show MotionClock;
export '../src/motion/animation/converter.dart'
    show MotionConverter, TextStyleMotionConverter;
export '../src/motion/animation/keyframes.dart'
    show KeyframeMode, KeyframeStop, KeyframeValue, MotionKeyframes;
export '../src/motion/animation/layout.dart'
    show
        LayoutChange,
        LayoutEntering,
        LayoutEntry,
        LayoutItem,
        LayoutLeaving,
        LayoutMotion,
        LayoutPlan,
        LayoutPlanner,
        LayoutStaying;
export '../src/motion/animation/listen.dart'
    show RenderListenable, RenderListening;
export '../src/motion/animation/loop.dart' show MotionLoop;
export '../src/motion/animation/match.dart' show MatchPolicy;
export '../src/motion/animation/motion.dart' show Motion, MotionSelect;
export '../src/motion/animation/numeric_text.dart' show NumericRollDirection;
export '../src/motion/animation/part.dart' show MotionPart;
export '../src/motion/animation/pose.dart' show MotionPose;
export '../src/motion/animation/presence.dart' show Presence, PresenceStatus;
export '../src/motion/animation/presented.dart'
    show PredictiveBack, Presented, PresentedProgress;
export '../src/motion/animation/projection.dart'
    show Projection, ProjectionDirection, ProjectionExit;
export '../src/motion/animation/ramp.dart' show Ramp;
export '../src/motion/animation/rect.dart'
    show MotionRect, RectAnimation, RectVelocity;
export '../src/motion/animation/rest.dart' show MotionRest;
export '../src/motion/animation/rubber_band.dart' show RubberBand;
export '../src/motion/animation/scroll_physics.dart'
    show PagingPhysics, ScrollDeceleration, ScrollStep, ScrollToTopCurve;
export '../src/motion/animation/selection.dart' show MotionSelection;
export '../src/motion/animation/signal.dart' show MotionSignal;
export '../src/motion/animation/source_geometry.dart'
    show SourceGeometry, Sourced;
export '../src/motion/animation/symbol_effect.dart'
    show
        AppearSymbolEffect,
        BounceSymbolEffect,
        BreatheSymbolEffect,
        DisappearSymbolEffect,
        PulseSymbolEffect,
        RotateSymbolEffect,
        ScaleSymbolEffect,
        SymbolEffect,
        SymbolEffectDirection,
        SymbolEffectMotion,
        SymbolEffectOptions,
        SymbolEffectRepeat,
        WiggleSymbolEffect;
export '../src/motion/animation/traits.dart' show MotionTraits;
export '../src/motion/animation/transaction.dart'
    show
        MotionTransaction,
        MotionTransactionKey,
        withAnimation,
        withSpring,
        withTransaction,
        withoutAnimation;
export '../src/motion/animation/value.dart' show MotionValue;
export '../src/motion/animation/value_animation.dart' show MotionValueAnimation;
