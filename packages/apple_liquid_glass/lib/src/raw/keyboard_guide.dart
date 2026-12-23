import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/keyboard.dart'
    show followsKeyboardHeight;
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart'
    show keyboardSpring;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show MotionClock;

/// Where what rides on the software keyboard stands over the bottom of its
/// box, in each frame: a bar seated on the keyboard, a panel kept above it.
///
/// UIKit: `UIKeyboardLayoutGuide`, which UIKit moves inside the keyboard's
/// animation, aimed at its end frame.
///
/// While the keyboard moves as UIKit announces it
/// ([GlassKeyboardPhase.showing] and [GlassKeyboardPhase.hiding]) the guide
/// heads where the keyboard comes to rest in the box ([GlassKeyboard.of]) on
/// the keyboard's own spring, from where it stands; at once for a move that
/// takes no time. The spring is critically damped, response 0.2667 s, laid
/// out inside the keyboard's animation: measured on a sheet following the
/// keyboard on the iOS 27.2 simulator; no bar has been measured on it.
/// Elsewhere it is the keyboard's height in each frame
/// ([GlassKeyboard.heightOf]): where nothing reports the keyboard, while a
/// finger drags it and until it rests after the drag, and while it rests,
/// where the guide settles on the spring first if it still moves. Under a
/// [GlassKeyboardInsets] both are that box's.
///
/// A host [read]s the keyboard where its context reads it whenever that
/// changes, and lays out from [value]: a render object that listens to the
/// guide and marks its layout moves with the keyboard without a build. The
/// guide tells its listeners in the frame it changes, from a read as well as
/// from the clock's frames.
///
/// ```dart
/// late final _guide = GlassKeyboardGuide(
///   clock: MotionClockScope.of(context),
/// );
///
/// @override
/// void didChangeDependencies() {
///   super.didChangeDependencies();
///   _guide.read(context);
/// }
/// ```
final class GlassKeyboardGuide({required final MotionClock _clock})
    extends ChangeNotifier
    implements ValueListenable<double> {
  /// Creates a guide at the bottom of its box, stepped on `clock`.
  this;

  late final _motion = MotionValue<double>(
    0,
    spring: keyboardSpring,
    converter: MotionConverter.length,
    clock: _clock,
  );
  bool _springing = false;
  bool _read = false;
  bool _held = false;
  double _still = 0;
  double _target = 0;

  @override
  double get value => _springing ? _motion.value : _still;

  /// Where the latest [read] sends the guide.
  double get target => _target;

  /// Whether the latest [read] aims at [target] over time: while UIKit
  /// announces the keyboard moving over a nonzero duration, what rides on
  /// the keyboard heads there on the keyboard's spring; otherwise it is at
  /// [target] at once.
  bool get springs => _springs;
  bool _springs = false;

  /// Whether the guide stands where it is, taking reads without following
  /// them; let go, it is at once where the latest [read] sends it.
  bool get held => _held;
  set held(bool value) {
    if (value == _held) return;
    _held = value;
    _stand(value ? this.value : _target);
  }

  /// Takes the keyboard where [context] reads it. With [jump] the guide is
  /// there at once, for a host whose own motion carries what rides on it,
  /// as a search field's focus transition carries the field.
  void read(BuildContext context, {bool jump = false}) {
    final live = GlassKeyboard.heightOf(context);
    final keyboard = GlassKeyboard.of(context);
    final follows = followsKeyboardHeight(context);
    final first = !_read;
    _read = true;
    final aims =
        !follows &&
        (keyboard.phase == GlassKeyboardPhase.showing ||
            keyboard.phase == GlassKeyboardPhase.hiding);
    _target = aims ? keyboard.restHeight : live;
    _springs = aims && keyboard.duration != Duration.zero;
    if (_held) return;
    if (first ||
        jump ||
        follows ||
        (aims ? keyboard.duration == Duration.zero : !_springing)) {
      _stand(_target);
    } else {
      _springTo(_target);
    }
  }

  void _stand(double value) {
    final was = this.value;
    if (_springing) {
      _springing = false;
      _motion.removeListener(_stepped);
    }
    _still = value;
    if (value != was) notifyListeners();
  }

  void _springTo(double target) {
    final t = _clock.now;
    if (!_springing) {
      if (_still == target) return;
      _motion.snap(t, _still);
      _springing = true;
      _motion.addListener(_stepped);
    } else if (_motion.target == target) {
      return;
    }
    _motion.retarget(t, target);
  }

  void _stepped() {
    if (_motion.restsAt(_clock.now)) {
      _springing = false;
      _motion.removeListener(_stepped);
      _still = _motion.target;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    if (_springing) _motion.removeListener(_stepped);
    super.dispose();
  }
}
