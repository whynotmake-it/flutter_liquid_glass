import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_values.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// Where the rest of a touch goes after a hand-off: a receiving region in
/// another subtree or an overlay (`InputRegion(port:)`).
///
/// The source keeps the touch, so nothing is cancelled when the receiver
/// appears above the finger. Forwarded inputs keep their stamps and are
/// mapped into the receiver's coordinates as each one is delivered. While
/// no receiver is bound they wait, so a menu built a frame after the hold
/// still hears the touch from the hand-off on; a touch that ends before a
/// receiver comes is dropped, as its source has ended it.
///
/// ```dart
/// final port = InputPort();
/// LongPressInteraction(onStart: open).sequenced(port.forward);
/// // in the menu: InputZones(port: port, slides: true, zones: rows, ...)
/// ```
///
/// See also:
///
///  * [Interaction.sequenced], which hands a touch on once an interaction
///    recognizes.
///  * `InputRegion.port`, the receiving side on a box.
///  * `InputZones.port`, the receiving side on zones.
final class InputPort() {
  /// Creates a port with no receiver.
  this;

  final List<PortEvent> _waiting = [];
  void Function(PortEvent event)? _receiver;

  /// The interaction a source hands a touch on to:
  /// `hold.sequenced(port.forward)`.
  ///
  /// One source forwards at a time.
  late final Interaction forward = _PortForward(this);

  void _send(PortEvent event) {
    if (event.handOff) _waiting.clear();
    final receiver = _receiver;
    if (receiver != null) {
      receiver(event);
    } else if (event._ends) {
      _waiting.clear();
    } else {
      _waiting.add(event);
    }
  }
}

/// How an input host receives the touches an [InputPort] hands to it
/// (`InputRegion(port:)` does).
@internal
extension InputPortReceiving on InputPort {
  /// Makes [receiver] the receiver and delivers what waited.
  ///
  /// The host builds its own down from a hand-off ([PortEvent.handOff]),
  /// maps each later event into its coordinates with [PortEvent.input] as
  /// it arrives, and hands the result to its session.
  void attach(void Function(PortEvent event) receiver) {
    _receiver = receiver;
    final waiting = List<PortEvent>.of(_waiting);
    _waiting.clear();
    waiting.forEach(receiver);
  }

  /// Drops [receiver] if it is the receiver.
  ///
  /// Compared by equality, as a method torn off twice is equal but not
  /// identical.
  void detach(void Function(PortEvent event) receiver) {
    if (_receiver == receiver) _receiver = null;
  }
}

enum _PortPhase() {
  /// The hand-off.
  down,

  /// A move.
  move,

  /// The release.
  up,

  /// The touch ended without a release.
  cancel,
}

/// One pointer input an [InputPort] hands on, in global coordinates, as its
/// receiver hears it ([InputPortReceiving.attach]).
@immutable
final class const PortEvent._({
  required final _PortPhase _phase,

  /// The input's stamp.
  required final double time,

  /// The pointer.
  required final int pointer,

  /// Where it is, in global coordinates; zero for a cancel.
  final Offset position = Offset.zero,
  final Offset _velocity = Offset.zero,
  final bool _heldStill = false,
  final PointerDeviceKind _kind = PointerDeviceKind.touch,
  final int _buttons = kPrimaryButton,
  final PointerCancelReason _reason = PointerCancelReason.platform,
}) {
  /// Whether this is the hand-off: the down that starts the touch in the
  /// receiver.
  ///
  /// The receiver builds that down itself, from [time], [pointer],
  /// [position] and what only it knows: its reach, the scroll views and a
  /// host around it, its gesture settings, the text direction.
  bool get handOff => _phase == _PortPhase.down;

  bool get _ends => _phase == _PortPhase.up || _phase == _PortPhase.cancel;

  /// A later input of the touch in a receiver's coordinates: [toLocal]
  /// takes global coordinates to those of the down the receiver built from
  /// the hand-off, and [regionBox] is the receiver's box in them as it is
  /// at this input (see [PointerMoveInput.regionBox]).
  ///
  /// A hand-off has no input here ([handOff]).
  TouchInput input(Matrix4 toLocal, {required Rect regionBox}) =>
      switch (_phase) {
        _PortPhase.down => throw StateError(
          'a hand-off is a down its receiver builds',
        ),
        _PortPhase.move => PointerMoveInput(
          time: time,
          pointer: pointer,
          position: PointerEvent.transformPosition(toLocal, position),
          regionBox: regionBox,
          globalPosition: position,
        ),
        _PortPhase.up => PointerUpInput(
          time: time,
          pointer: pointer,
          position: PointerEvent.transformPosition(toLocal, position),
          regionBox: regionBox,
          velocity: PointerEvent.transformDeltaViaPositions(
            untransformedEndPosition: position + _velocity,
            untransformedDelta: _velocity,
            transform: toLocal,
          ),
          heldStill: _heldStill,
          globalPosition: position,
          globalVelocity: _velocity,
        ),
        _PortPhase.cancel => PointerCancelInput(
          time: time,
          pointer: pointer,
          reason: _reason,
        ),
      };
}

/// Package-internal facts of a hand-off, for an input host that builds its
/// own down.
@internal
extension PortEventInternal on PortEvent {
  /// What touched.
  PointerDeviceKind get kind => _kind;

  /// The buttons it pressed.
  int get buttons => _buttons;
}

/// Forwards what it hears to its port, in global coordinates.
final class _PortForward(final InputPort port) extends Interaction {
  this : super(role: InteractionRole.gesture);

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        port._send(
          PortEvent._(
            phase: _PortPhase.down,
            time: input.time,
            pointer: input.pointer,
            position: input.globalPosition,
            kind: input.kind,
            buttons: input.buttons,
          ),
        );
      case PointerMoveInput():
        port._send(
          PortEvent._(
            phase: _PortPhase.move,
            time: input.time,
            pointer: input.pointer,
            position: input.globalPosition,
          ),
        );
      case PointerUpInput():
        port._send(
          PortEvent._(
            phase: _PortPhase.up,
            time: input.time,
            pointer: input.pointer,
            position: input.globalPosition,
            velocity: input.globalVelocity,
            heldStill: input.heldStill,
          ),
        );
      case PointerCancelInput():
        port._send(
          PortEvent._(
            phase: _PortPhase.cancel,
            time: input.time,
            pointer: input.pointer,
            reason: input.reason,
          ),
        );
      default:
    }
    return InteractionUpdate.none;
  }
}
