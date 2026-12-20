import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/animation/traits.dart';
import 'package:flutter/foundation.dart';

/// A typed value that a change carries to the layout it causes, as it
/// carries its spring: [withTransaction] sets it around the change, and a
/// layout host reads it with [MotionTransaction.layoutValue] in the frame
/// the change lands in.
///
/// SwiftUI: `TransactionKey`.
///
/// A key equals only itself: make it once, keep it in a final field, and
/// write and read through it.
///
/// ```dart
/// final pageTurn = MotionTransactionKey<bool>(false, debugLabel: 'turn');
///
/// withTransaction(pageTurn, true, () => setState(() => page++));
///
/// // In a layout host, in the frame the change lands in:
/// final turning = MotionTransaction.layoutValue(pageTurn);
/// ```
///
/// See also:
///
///  * [withTransaction], which gives a key its value for some changes.
///  * [MotionTransaction.layoutValue], which reads it.
final class MotionTransactionKey<T>(
  /// What the key reads where no transaction sets it.
  final T defaultValue, {

  /// A name for the key in debug output.
  final String? debugLabel,
}) {
  /// Creates a key that reads [defaultValue] where no transaction sets it.
  this;

  @override
  String toString() =>
      'MotionTransactionKey<$T>(${debugLabel ?? shortHash(this)})';
}

/// What the latest outermost transaction gave a frame's layout.
@immutable
final class const _LayoutTransaction({
  required final MotionAnimation? animation,
  required final Map<MotionTransactionKey<Object?>, Object?> values,
  required final double start,
}) {}

/// What the `withAnimation`, `withSpring`, `withoutAnimation` and
/// `withTransaction` bodies leave for layout: a layout host reads
/// [layoutAnimation], the animation of the frame's layout changes, to slide
/// what it lays out on the app's animation, [layoutWait], how long it
/// waits before they start, and [layoutValue], what else the changes carry.
///
/// SwiftUI: `Transaction`.
///
/// The latest outermost transaction that gives layout an animation or a
/// value gives it all three, replacing what an earlier one in the frame
/// gave.
///
/// See also:
///
///  * [withSpring], which opens one.
///  * [withTransaction], which gives it a value.
///  * `MotionLayout`, which slides on the animation left for layout.
abstract final class MotionTransaction() {
  static final List<OpenTransaction> _stack = [];

  // How many transaction bodies run now, value ones included, and what the
  // ones that closed inside the outermost give the frame's layout once it
  // closes; a value with the depth it was set at, the innermost winning.
  static int _depth = 0;
  static MotionAnimation? _pendingAnimation;
  static double _pendingDelay = 0;
  static final _pendingValues =
      <MotionTransactionKey<Object?>, (int, Object?)>{};

  static _LayoutTransaction? _layout;
  static final List<VoidCallback> _afterward = [];

  /// The animation of the frame's layout changes: that of the latest
  /// outermost `withAnimation`, `withSpring` or `withoutAnimation`
  /// ([Spring.immediate]) that closed after the previous frame drew, or null.
  ///
  /// SwiftUI and UIKit both slide layout on a curve as on a spring. A
  /// tracking transaction never sets it, so a finger moving one value does
  /// not slide unrelated layout. A delayed transaction gives layout its
  /// delay through [layoutWait].
  ///
  /// It is kept only while a host that reads it is attached, and forgotten
  /// once the frame it belongs to has drawn. A host jumps while it is null
  /// unless it has an animation of its own.
  static MotionAnimation? get layoutAnimation => _layout?.animation;

  /// How long a layout host on [clock] waits from its time now before it
  /// starts the frame's layout changes, in seconds: until the time the
  /// transaction that gave the frame its layout ran at (the input's own stamp
  /// inside an input callback, [MotionClock.input]) plus its delay; none
  /// where nothing starts later or [clock] is not [MotionClock.instance], as
  /// a host on another clock starts its changes at its own time.
  ///
  /// A layout host waits so, as the values the same delayed transaction
  /// changes do.
  static double layoutWait(MotionClock clock) {
    final start = _layout?.start;
    if (start == null || !identical(clock, MotionClock.instance)) return 0;
    return math.max(0, start - clock.now);
  }

  /// The value [key] has for the frame's layout changes: the one the
  /// innermost `withTransaction` of [key] gave them, or the key's
  /// [MotionTransactionKey.defaultValue] where none did.
  ///
  /// It is kept and forgotten with [layoutAnimation].
  static T layoutValue<T>(MotionTransactionKey<T> key) {
    final values = _layout?.values;
    if (values == null || !values.containsKey(key)) return key.defaultValue;
    return values[key] as T;
  }

  static OpenTransaction? get _current {
    if (_stack.isEmpty) return null;
    for (final transaction in _stack) {
      if (transaction.animation.isImmediate) return transaction;
    }
    return _stack.last;
  }

  static void _enter() {
    if (_depth == 0) {
      _pendingAnimation = null;
      _pendingDelay = 0;
      _pendingValues.clear();
    }
    _depth++;
  }

  static void _run(OpenTransaction transaction, VoidCallback changes) {
    _enter();
    _stack.add(transaction);
    try {
      changes();
    } finally {
      _stack.removeLast();
      _depth--;
    }
    if (_stack.isEmpty && !transaction.tracking) {
      _pendingAnimation = transaction.animation;
      _pendingDelay = transaction.delay;
    }
    if (_depth == 0) _close();
  }

  static void _runValue(
    MotionTransactionKey<Object?> key,
    Object? value,
    VoidCallback changes,
  ) {
    _enter();
    final depth = _depth;
    try {
      changes();
    } finally {
      _depth--;
    }
    final inner = _pendingValues[key];
    if (inner == null || inner.$1 <= depth) {
      _pendingValues[key] = (depth, value);
    }
    if (_depth == 0) _close();
  }

  static void _close() {
    _give();
    while (_afterward.isNotEmpty) {
      _afterward.removeAt(0)();
    }
  }

  // Runs [action] once no transaction body is open, so what it changes
  // moves on its own terms and not on the body's.
  static void _outside(VoidCallback action) {
    if (_depth == 0) {
      action();
    } else {
      _afterward.add(action);
    }
  }

  static void _give() {
    final notify = onLayoutTransaction;
    final animation = _pendingAnimation;
    if (notify == null || (animation == null && _pendingValues.isEmpty)) {
      return;
    }
    _layout = _LayoutTransaction(
      animation: animation,
      values: {
        for (final MapEntry(:key, :value) in _pendingValues.entries)
          key: value.$2,
      },
      start: MotionClock.instance.now + _pendingDelay,
    );
    notify();
  }
}

/// Called when an outermost transaction closes and gives the frame its
/// layout ([MotionTransaction.layoutAnimation], [MotionTransaction.layoutWait]
/// and [MotionTransaction.layoutValue]); set while a view has layout to
/// animate.
@internal
VoidCallback? onLayoutTransaction;

/// Forgets what the frame's layout was given once the frame it belongs to
/// has drawn.
@internal
void clearLayoutTransaction() => MotionTransaction._layout = null;

/// How the changes made inside one `withAnimation`, `withSpring` or
/// `withoutAnimation` body move.
@internal
@immutable
final class const OpenTransaction({
  /// The animation the changes follow, resolved for Reduce Motion by each
  /// value from its motion's traits; [Spring.immediate] when they jump.
  required final MotionAnimation animation,

  /// Whether a finger drives the changes, so values follow the spring's
  /// tracking spring.
  final bool tracking = false,

  /// Seconds before the values turn toward their new targets.
  final double delay = 0,

  /// What waits for the values the changes send.
  final TransactionCompletion? completion,
}) {}

/// What a transaction's completion waits for: every value its body sent
/// somewhere, until each has settled or a later change takes one over.
@internal
final class TransactionCompletion(final ValueChanged<bool> _done) {
  final List<(Listenable, bool Function())> _parts = [];
  bool _fired = false;

  /// Waits for [part] too, until [settled] answers true.
  void join(Listenable part, bool Function() settled) {
    if (_fired) return;
    _parts.add((part, settled));
    part.addListener(_check);
  }

  /// Ends the wait unfinished: a later change took a value over.
  void interrupt() => _fire(finished: false);

  /// Ends the body: the wait ends once every value settled, at once if all
  /// have.
  void close() => _check();

  void _check() {
    if (_parts.every((part) => part.$2())) _fire(finished: true);
  }

  void _fire({required bool finished}) {
    if (_fired) return;
    _fired = true;
    for (final (part, _) in _parts) {
      part.removeListener(_check);
    }
    _parts.clear();
    MotionTransaction._outside(
      () => notifyGuardedWith([_done], finished, 'while running a completion'),
    );
  }
}

/// The innermost open transaction, or null outside a transaction body.
@internal
OpenTransaction? get currentMotionTransaction => MotionTransaction._current;

/// Animates every motion value whose target [changes] sets, using [animation]
/// (a [Spring], a [TimingCurve] or an app's [MotionSimulation]).
///
/// UIKit: `UIView.animate(withDuration:...)` and
/// `UIView.animate(springDuration:bounce:)`. SwiftUI: `withAnimation(_:_:)`.
///
/// Inside an enclosing [withoutAnimation] the changes jump. Under Reduce
/// Motion each value resolves [animation] via [MotionAnimation.resolve]
/// against its motion's [MotionTraits.reduceMotion].
///
/// Layout follows [animation] ([MotionTransaction.layoutAnimation]). A
/// finger drives changes through [withSpring]'s `tracking`.
///
/// [completion] runs once every value [changes] sends somewhere has come to
/// rest, with `true`, or as soon as a later change sends one of them
/// elsewhere, with `false` (UIKit's completion, SwiftUI's `completion:`).
/// It runs at once where nothing moves, and does not wait for the layout
/// the changes cause.
///
/// See also:
///
///  * [withSpring], for a spring.
///  * [withoutAnimation], which makes the changes jump.
///  * `MotionValue.animate`, the same change with an explicit time.
void withAnimation(
  MotionAnimation animation,
  VoidCallback changes, {
  double delay = 0,
  ValueChanged<bool>? completion,
}) => _animate(
  animation,
  changes,
  tracking: false,
  delay: delay,
  completion: completion,
);

void _animate(
  MotionAnimation animation,
  VoidCallback changes, {
  required bool tracking,
  required double delay,
  required ValueChanged<bool>? completion,
}) {
  final waits = completion == null ? null : TransactionCompletion(completion);
  MotionTransaction._run(
    OpenTransaction(
      animation: animation,
      tracking: tracking,
      delay: delay,
      completion: waits,
    ),
    changes,
  );
  waits?.close();
}

/// Animates every motion value whose target [changes] sets, on [spring].
///
/// UIKit: `UIView.animate(springDuration:bounce:)`. SwiftUI:
/// `withAnimation(_:_:)`.
///
/// A value already moving continues from where it is, at the speed it has
/// plus the spring's retarget [Spring.impulse], if any. With [tracking] a
/// finger drives the changes: the values follow the spring's tracking
/// spring and layout stays as it was; a tracking change that jumps is
/// `withSpring(Spring.immediate, tracking: true)`.
/// With a [delay] in seconds each value keeps its course for that long
/// before it heads to the new target; its target reads the new value at
/// once. Inside an enclosing [withoutAnimation] the changes jump. Under
/// Reduce Motion each value moves on [spring]'s reduced alternative
/// ([MotionTraits.reduceMotion] of its motion).
///
/// The changes start at the clock's time: inside an input callback that is
/// the input's own stamp (`MotionClock.input`).
///
/// It also animates what layout does in the frame it closes before: a
/// `MotionLayout` slides its children on [spring], after [delay] too.
///
/// [completion] runs as [withAnimation]'s does.
///
/// See also:
///
///  * [withAnimation], which takes a curve as well.
///  * [withoutAnimation], which makes the changes jump.
///  * `MotionValue.retarget`, the same change with an explicit time.
void withSpring(
  Spring spring,
  VoidCallback changes, {
  bool tracking = false,
  double delay = 0,
  ValueChanged<bool>? completion,
}) => _animate(
  spring,
  changes,
  tracking: tracking,
  delay: delay,
  completion: completion,
);

/// Makes every motion value whose target [changes] sets jump there, even
/// inside an enclosing [withAnimation] or [withSpring].
///
/// UIKit: `UIView.performWithoutAnimation`.
///
/// A `MotionLayout` changed in the frame it closes before jumps too.
///
/// See also:
///
///  * [withSpring], which animates the changes.
///  * `MotionValue.snap`, which makes one value jump at an explicit time.
void withoutAnimation(VoidCallback changes) => MotionTransaction._run(
  const OpenTransaction(animation: Spring.immediate),
  changes,
);

/// Gives [key] the [value] for the changes [changes] makes: the layout they
/// cause reads it with [MotionTransaction.layoutValue] in the frame they
/// land in, beside the spring of an enclosing [withSpring].
///
/// SwiftUI: `withTransaction(_:_:_:)`.
///
/// It animates nothing of its own: the changes move as an enclosing
/// [withSpring], [withAnimation] or [withoutAnimation] moves them, and jump
/// outside one. Where transactions inside one another set the same key, the
/// innermost wins; [withoutAnimation] keeps the values around and inside it.
///
/// ```dart
/// withSpring(Spring.smooth, () {
///   withTransaction(pageTurn, true, () => setState(() => page++));
/// });
/// ```
///
/// See also:
///
///  * [MotionTransactionKey], which names the value.
///  * [withSpring], which gives the same layout its spring.
void withTransaction<T>(
  MotionTransactionKey<T> key,
  T value,
  VoidCallback changes,
) => MotionTransaction._runValue(key, value, changes);
