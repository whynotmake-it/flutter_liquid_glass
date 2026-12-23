part of 'package:apple_liquid_glass/src/motion/animation/animation.dart';

/// The distance from critical damping (1) within which a spring is treated
/// as critically damped to avoid numerical cancellation in the overdamped form.
const double _criticalDampingTolerance = 1e-9;

/// Whether a spring of damping ratio [z] oscillates: below critical by more
/// than [_criticalDampingTolerance].
@internal
bool isUnderdamped(double z) => z < 1 - _criticalDampingTolerance;

/// Whether a spring of damping ratio [z] is solved as exactly critical.
@internal
bool isNearCritical(double z) => (z - 1).abs() <= _criticalDampingTolerance;

const double _settlingConstant = 9.2335;

/// A spring's settling duration times its natural frequency, at damping ratio
/// [z] > 0: the constant iOS settles by at or above critical damping, and below
/// it the 0.001 envelope `ln(1000 / sqrt(1 - z^2)) / z`, an approximation.
double _settlingPhase(double z) => isUnderdamped(z)
    ? math.log(1000 / math.sqrt(1 - z * z)) / z
    : _settlingConstant;

/// How a value travels to its target: a damped spring.
///
/// UIKit: `UISpringTimingParameters`. SwiftUI: `Spring`. Flutter:
/// [SpringDescription].
///
/// A spring can be written in four equivalent forms:
/// - SwiftUI's perceptual [duration] and [bounce] ([Spring.new]);
/// - UIKit's [response] and [dampingRatio] ([Spring.response]);
/// - Physical [mass], [stiffness] and [damping] ([Spring.mass]);
/// - UIKit's legacy [settlingDuration] and [dampingRatio] ([Spring.settling]).
///
/// A bounce of 0 is critically damped, above 0 overshoots, below 0 is
/// overdamped; the damping ratio is `1 - bounce` for a bounce of 0 or more
/// and `1 / (1 + bounce)` below it.
///
/// Besides the physics a spring carries what iOS pairs with it: the [tracking]
/// spring used while a finger drives the value, the retarget [impulse] and a
/// [reduced] alternative for Reduce Motion.
///
/// Fidelity: [smooth], [snappy], [bouncy], [interactive] and the default
/// [Spring.new] keep SwiftUI's nominal duration and bounce.
///
/// Fitted to the iOS 27.2 simulator's frames, which read them within 5 % in
/// duration and 0.04 in damping ratio (animation API passport,
/// "SwiftUI `Animation` through `UIView.animate`").
///
/// See also:
///
///  * [TimingCurve], for motion over a fixed duration.
///  * `withSpring`, which animates changes on a spring.
///  * `SpringSimulation`, which a value evaluates a spring with.
@immutable
final class Spring extends MotionAnimation {
  /// Creates a spring from SwiftUI's perceptual [duration], in seconds, and
  /// [bounce].
  const Spring({
    double duration = 0.5,
    double this._bounce = 0,
    this.tracking,
    this.impulse = 0,
    this.reduced,
  }) : _response = duration,
       _dampingRatio = null,
       _mass = 1,
       _stiffness = null,
       _damping = null,
       isImmediate = false,
       super._();

  /// Creates a spring from UIKit's [response], the undamped period in
  /// seconds, and [dampingRatio], where 1 is critically damped and below 1
  /// overshoots.
  const Spring.response(
    double response, {
    double this._dampingRatio = 1,
    this.tracking,
    this.impulse = 0,
    this.reduced,
  }) : _response = response,
       _bounce = null,
       _mass = 1,
       _stiffness = null,
       _damping = null,
       isImmediate = false,
       super._();

  /// Creates a spring from physical [mass], [stiffness] and [damping].
  ///
  /// UIKit: `UISpringTimingParameters(mass:stiffness:damping:)`.
  /// SwiftUI: `Spring(mass:stiffness:damping:)`.
  const Spring.mass({
    required double stiffness,
    required double damping,
    double mass = 1,
    this.tracking,
    this.impulse = 0,
    this.reduced,
  }) : assert(mass > 0, 'mass must be positive'),
       assert(stiffness > 0, 'stiffness must be positive'),
       assert(damping >= 0, 'damping must be non-negative'),
       _mass = mass,
       _stiffness = stiffness,
       _damping = damping,
       _response = null,
       _dampingRatio = null,
       _bounce = null,
       isImmediate = false,
       super._();

  /// Creates a spring whose [settlingDuration] is [duration] seconds at
  /// [dampingRatio], matching UIKit's legacy
  /// `UIView.animate(withDuration:usingSpringWithDamping:)` (`m = 1`).
  ///
  /// The settling law is UIKit's at and above critical damping and an
  /// approximation below it; see [settlingDuration].
  factory Spring.settling({
    required double duration,
    required double dampingRatio,
    Spring? tracking,
    double impulse = 0,
    Spring? reduced,
  }) {
    assert(dampingRatio > 0, 'dampingRatio must be positive');
    if (duration <= 0) return immediate;
    final omega = _settlingPhase(dampingRatio) / duration;
    return Spring.response(
      2 * math.pi / omega,
      dampingRatio: dampingRatio,
      tracking: tracking,
      impulse: impulse,
      reduced: reduced,
    );
  }

  const Spring._immediate()
    : _response = 0,
      _dampingRatio = 1,
      _bounce = null,
      _mass = 1,
      _stiffness = null,
      _damping = null,
      tracking = null,
      impulse = 0,
      reduced = null,
      isImmediate = true,
      super._();

  /// The spring [t] of the way from [a] to [b], in the [Spring.response]
  /// form: its [response], [dampingRatio] and [impulse] move with [t], and
  /// its [mass] is 1, which moves a value as the ends' masses do.
  ///
  /// The [tracking] springs lerp the same way, a missing one standing for
  /// its spring; the [reduced] alternatives lerp as nullable springs, a
  /// missing one jumping at the middle. Equal ends, and the ends themselves
  /// at 0 and 1, come back unchanged; with a null end the result jumps at
  /// the middle.
  static Spring? lerp(Spring? a, Spring? b, double t) {
    if (identical(a, b) || a == b) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    if (t == 0) return a;
    if (t == 1) return b;
    final aTracking = a.tracking;
    final bTracking = b.tracking;
    return Spring.response(
      lerpDouble(a.response, b.response, t)!,
      dampingRatio: lerpDouble(a.dampingRatio, b.dampingRatio, t)!,
      tracking: aTracking == null && bTracking == null
          ? null
          : lerp(aTracking ?? a, bTracking ?? b, t),
      impulse: lerpDouble(a.impulse, b.impulse, t)!,
      reduced: lerp(a.reduced, b.reduced, t),
    );
  }

  /// A change that takes no time: the value jumps to its target.
  static const Spring immediate = Spring._immediate();

  /// SwiftUI's `.smooth`: 0.5 s, no bounce.
  static const Spring smooth = Spring();

  /// SwiftUI's `.snappy`: 0.5 s, bounce 0.15.
  static const Spring snappy = Spring(bounce: 0.15);

  /// SwiftUI's `.bouncy`: 0.5 s, bounce 0.3.
  static const Spring bouncy = Spring(bounce: 0.3);

  /// SwiftUI's `.interactiveSpring`: 0.15 s, bounce 0.15, for a value that
  /// follows a finger.
  static const Spring interactive = Spring(duration: 0.15, bounce: 0.15);

  /// UIKit's default `UISpringTimingParameters()` and keyboard curve (curve 7):
  /// mass 3, stiffness 1000, damping 500 (`dampingRatio` 4.564, settling
  /// duration 0.5058 s).
  ///
  /// Measured on the iOS 27.2 simulator (animation API passport, "Springs").
  static const Spring keyboard = Spring.mass(
    mass: 3,
    stiffness: 1000,
    damping: 500,
  );

  final double? _bounce;
  final double? _response;
  final double? _dampingRatio;
  final double _mass;
  final double? _stiffness;
  final double? _damping;

  @override
  final bool isImmediate;

  /// The spring a value follows while a finger drives it, or null to use
  /// this spring.
  final Spring? tracking;

  /// The duration, in seconds, of the push a changed target gives the value:
  /// its velocity grows by this times the change of target times the stiffness
  /// of the spring it moves on, the [tracking] spring while a finger drives it.
  ///
  /// UIKit's retarget impulse; 0 for none. A tracking spring's own impulse is
  /// not used.
  final double impulse;

  @override
  final Spring? reduced;

  /// The spring mass; 1 unless constructed with [Spring.mass].
  double get mass => _mass;

  /// The undamped period, in seconds.
  double get response {
    if (_response case final value?) return value;
    return 2 * math.pi / math.sqrt(_stiffness! / _mass);
  }

  /// The damping ratio; 1 is critically damped.
  double get dampingRatio {
    if (_dampingRatio case final ratio?) return ratio;
    if (_damping case final c?) {
      return c / (2 * math.sqrt(_stiffness! * _mass));
    }
    final bounce = _bounce!;
    return bounce >= 0 ? 1 - bounce : 1 / (1 + bounce);
  }

  /// SwiftUI's perceptual duration, in seconds: the [response].
  double get duration => response;

  /// SwiftUI's bounce: `1 - dampingRatio` up to critical damping and
  /// `1 / dampingRatio - 1` beyond it.
  double get bounce {
    final bounce = _bounce;
    if (bounce != null) return bounce;
    final ratio = dampingRatio;
    return ratio <= 1 ? 1 - ratio : 1 / ratio - 1;
  }

  /// The angular frequency of the undamped spring, in radians per second.
  double get omega => _stiffness != null
      ? math.sqrt(_stiffness / _mass)
      : 2 * math.pi / response;

  /// The spring stiffness `k`.
  double get stiffness => _stiffness ?? _mass * omega * omega;

  /// The damping coefficient `c`.
  double get damping => _damping ?? 2 * dampingRatio * _mass * omega;

  /// The estimated settling duration, in seconds, matching UIKit's
  /// `CASpringAnimation.settlingDuration` / `UISpringTimingParameters`.
  ///
  /// For `dampingRatio >= 1`, uses UIKit's exact formula `9.2335 / omega`,
  /// which leaves the ratio out: above 1 the motion takes longer than it says
  /// ([keyboard] says 0.51 s and comes within a thousandth of its target after
  /// about 3.4).
  /// For `0 < dampingRatio < 1` it approximates with the 0.001 envelope
  /// `ln(1000 / sqrt(1 - z^2)) / (z * omega)`. Returns [double.infinity] for
  /// undamped springs (`dampingRatio <= 0`) and 0 for [Spring.immediate].
  ///
  /// Measured on the iOS 27.2 simulator: the formula at and above critical
  /// damping (animation API passport, "Springs").
  double get settlingDuration {
    if (isImmediate) return 0;
    final z = dampingRatio;
    if (z <= 0) return double.infinity;
    return _settlingPhase(z) / omega;
  }

  /// The spring used while a finger drives the value.
  Spring get trackingSpring => tracking ?? this;

  /// The physical description of this spring.
  ///
  /// A damping ratio within 1e-9 of 1 is described as exactly critical: the
  /// SDK picks its solution by the sign of the discriminant, and next to
  /// critical damping its overdamped form loses about 1e-8 of the distance
  /// to cancellation.
  SpringDescription get description {
    final ratio = isNearCritical(dampingRatio) ? 1.0 : dampingRatio;
    return SpringDescription(
      mass: _mass,
      stiffness: stiffness,
      damping: 2 * ratio * _mass * omega,
    );
  }

  @override
  Spring resolve({required bool reduceMotion}) =>
      reduceMotion ? (reduced ?? this) : this;

  /// A copy of this spring with the given [tracking], [impulse] and
  /// [reduced] replaced; [Spring.immediate] returns itself.
  Spring copyWith({
    Spring? tracking,
    double? impulse,
    Spring? reduced,
  }) {
    if (isImmediate) return this;
    if (_stiffness != null) {
      return Spring.mass(
        mass: _mass,
        stiffness: _stiffness,
        damping: _damping!,
        tracking: tracking ?? this.tracking,
        impulse: impulse ?? this.impulse,
        reduced: reduced ?? this.reduced,
      );
    }
    return Spring.response(
      response,
      dampingRatio: dampingRatio,
      tracking: tracking ?? this.tracking,
      impulse: impulse ?? this.impulse,
      reduced: reduced ?? this.reduced,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Spring &&
      other.isImmediate == isImmediate &&
      other.mass == mass &&
      other.response == response &&
      other.dampingRatio == dampingRatio &&
      other.tracking == tracking &&
      other.impulse == impulse &&
      other.reduced == reduced;

  @override
  int get hashCode => Object.hash(
    isImmediate,
    mass,
    response,
    dampingRatio,
    tracking,
    impulse,
    reduced,
  );

  @override
  String toString() => isImmediate
      ? 'Spring.immediate'
      : _stiffness != null
      ? 'Spring.mass(mass: $_mass, stiffness: $_stiffness, damping: $_damping)'
      : 'Spring.response($response, dampingRatio: $dampingRatio)';
}
