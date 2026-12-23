import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_session.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_values.dart';
import 'package:apple_liquid_glass/src/motion/input/pan_velocity.dart';
import 'package:apple_liquid_glass/src/motion/input/press_reach.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';

/// One stamped input to an [InteractionSession], at [time] on the motion
/// clock.
///
/// Input hosts are the only producers of inputs, so an app cannot add one.
/// The type is not sealed: a switch over it ends in a default, and a later
/// kind of input (a pinch, a pen's pressure) does not break it.
///
/// See also:
///
///  * [InteractionSession.handle], which takes inputs.
///  * [TouchInput], the inputs of one touch.
///  * [Interaction], which answers them.
@immutable
abstract final class const InteractionInput({
  /// The motion time of the input, in seconds.
  required final double time,
}) {
  /// Creates an input at [time].
  this;

  /// Where the input came from: [InputSource.pointer] for a touch, the
  /// mouse and the wheel.
  InputSource get source => InputSource.pointer;

  InteractionInput _shifted(Offset offset);
}

/// An input of one touch, from its [PointerDownInput] to its
/// [PointerUpInput] or [PointerCancelInput]: the touch of [pointer].
///
/// See also:
///
///  * [InteractionInput], every input, with the ones that need no touch.
///  * [InteractionSession], which follows one touch at a time.
sealed class const TouchInput({
  required super.time,

  /// The pointer.
  required final int pointer,
}) extends InteractionInput {
  /// Creates an input of the touch of [pointer] at [time].
  this;
}

/// A pointer touched the region.
///
/// See also:
///
///  * [PointerMoveInput], the moves that follow.
///  * [PointerUpInput], the lift.
///  * [PointerCancelInput], the end without a lift.
final class const PointerDownInput({
  required super.time,
  required super.pointer,

  /// Where it touched, in the region's coordinates.
  required final Offset position,

  /// The size of the region.
  required final Size regionSize,
  double? contactTime,

  /// Where the region takes pointers and where a press on it holds the
  /// finger.
  final PressReach reach = PressReach.box,
  final Offset? _globalPosition,

  /// What touched.
  final PointerDeviceKind kind = PointerDeviceKind.touch,

  /// The buttons it pressed.
  final int buttons = kPrimaryButton,

  /// The axes of the scroll views around the region.
  final Set<Axis> scrollAxes = const {},

  /// Whether an interaction around the region takes touches from the controls
  /// inside it ([Interaction.contendsWithControls]), such as a sheet's pan: the
  /// claims of a control then do not hold the touch, so the pan takes it once
  /// the finger travels far enough, and a release before that still activates
  /// the control.
  ///
  /// A control that recognizes its gesture first, as a slider's pan along its
  /// track does, holds the touch all the same.
  final bool contested = false,

  /// The device's gesture settings where the region sits, or null where
  /// the platform gives none.
  final DeviceGestureSettings? gestureSettings,

  /// The reading direction around the region where it touched; a
  /// right-to-left touch is heard through its [readingMirror] where travel
  /// follows it.
  final TextDirection textDirection = TextDirection.ltr,
}) extends TouchInput {
  /// Creates a down input.
  this : contactTime = contactTime ?? time;

  /// Where it touched, in global coordinates; [position] when the input
  /// did not say, as a replay recorded in the region's coordinates.
  Offset get globalPosition => _globalPosition ?? position;

  /// How far a tap's finger may stray and still tap: the device's touch
  /// slop, Flutter's `kTouchSlop` where the platform gives none.
  double get tapSlop => gestureSettings?.touchSlop ?? kTouchSlop;

  /// How far a finger travels before the scroll views around the region
  /// take it: the hit slop of Flutter's drag recognizers for the touch's
  /// [kind] (`computeHitSlop`), the touch slop for a finger and a pixel for
  /// a mouse.
  double get arenaSlop => computeHitSlop(kind, gestureSettings);

  /// When it touched; differs from [time] when the delivery was held back.
  final double contactTime;

  /// How a layout that follows the reading direction hears this touch:
  /// mirrored about the middle of the region's width ([regionSize]) when
  /// [textDirection] is right to left, as it came otherwise.
  ReadingMirror get readingMirror => textDirection == TextDirection.rtl
      ? ReadingMirror._(regionSize.width)
      : ReadingMirror.none;

  @override
  InteractionInput _shifted(Offset offset) =>
      copyWith(position: position + offset);
}

/// How the inputs of one touch are heard where its travel follows the
/// reading direction, so a control laid out left to right reads its travel
/// the same both ways.
///
/// A touch makes its own at the down ([PointerDownInput.readingMirror]); a
/// control keeps it for the rest of the touch and maps each input through
/// it ([map]).
///
/// See also:
///
///  * `DragInteraction.followsTextDirection`, a drag that hears its touch
///    through its mirror.
@immutable
final class const ReadingMirror._(final double? _width) {
  /// The mirror of a left-to-right touch: its inputs as they came.
  static const ReadingMirror none = ReadingMirror._(null);

  /// [input] as the layout hears it: its region position and box reflected
  /// about the middle of the region's width at the down, and a lift's
  /// velocity reversed along the width; global positions and velocities
  /// stay.
  T map<T extends TouchInput>(T input) {
    final width = _width;
    if (width == null) return input;
    Offset at(Offset position) => Offset(width - position.dx, position.dy);
    Rect box(Rect box) =>
        Rect.fromLTRB(width - box.right, box.top, width - box.left, box.bottom);
    return switch (input) {
      PointerDownInput() => input.copyWith(position: at(input.position)),
      PointerMoveInput() => input.copyWith(
        position: at(input.position),
        regionBox: box(input.regionBox),
      ),
      PointerUpInput() => input.copyWith(
        position: at(input.position),
        velocity: Offset(-input.velocity.dx, input.velocity.dy),
        regionBox: box(input.regionBox),
      ),
      PointerAcceptedInput() || PointerCancelInput() => input,
    } as T;
  }

  @override
  bool operator ==(Object other) =>
      other is ReadingMirror && other._width == _width;

  @override
  int get hashCode => _width.hashCode;

  @override
  String toString() => switch (_width) {
    final width? => 'ReadingMirror(width: $width)',
    null => 'ReadingMirror.none',
  };
}

/// A tracked pointer moved.
///
/// See also:
///
///  * [PointerDownInput], which starts the touch.
///  * [PointerUpInput], which ends it.
final class const PointerMoveInput({
  required super.time,
  required super.pointer,

  /// Where it is, in the region's coordinates.
  required final Offset position,

  /// The region's box as it is at this input, in the coordinates of
  /// [position]: those of the region at the touch-down.
  required final Rect regionBox,
  final Offset? _globalPosition,
}) extends TouchInput {
  /// Creates a move input.
  this;

  /// Where it is, in global coordinates; [position] when the input did not
  /// say.
  Offset get globalPosition => _globalPosition ?? position;

  @override
  InteractionInput _shifted(Offset offset) => copyWith(
    position: position + offset,
    regionBox: regionBox.shift(offset),
  );
}

/// A tracked pointer lifted.
///
/// See also:
///
///  * [PointerDownInput], which starts the touch.
///  * [PanVelocityTracker], which measures the velocity of the lift.
///  * [PointerCancelInput], the end without a lift.
final class const PointerUpInput({
  required super.time,
  required super.pointer,

  /// Where it lifted, in the region's coordinates.
  required final Offset position,

  /// The region's box as it is at this input, in the coordinates of
  /// [position] (see [PointerMoveInput.regionBox]).
  required final Rect regionBox,

  /// Its velocity at the lift, in logical pixels per second, as a pan
  /// reports it ([PanVelocityTracker]): a finger that stopped before it
  /// lifted releases at the speed it last moved at.
  final Offset velocity = Offset.zero,

  /// Whether the finger stayed still before it lifted
  /// ([PanVelocityTracker.heldStillAt]).
  ///
  /// A scroll view lets such a touch go at rest: UIKit hands
  /// `scrollViewWillEndDragging(_:withVelocity:targetContentOffset:)` zero
  /// while the pan still reports [velocity].
  final bool heldStill = false,
  final Offset? _globalPosition,
  final Offset? _globalVelocity,
}) extends TouchInput {
  /// Creates an up input.
  this;

  /// Where it lifted, in global coordinates; [position] when the input did
  /// not say.
  Offset get globalPosition => _globalPosition ?? position;

  /// [velocity] in global coordinates; [velocity] when the input did not
  /// say.
  Offset get globalVelocity => _globalVelocity ?? velocity;

  @override
  InteractionInput _shifted(Offset offset) => copyWith(
    position: position + offset,
    regionBox: regionBox.shift(offset),
  );
}

/// The gesture arena gave the region the touch of [pointer]: no other
/// gesture competes for it any more.
///
/// Flutter: `GestureArenaMember.acceptGesture`. An input host sends it when
/// the region is alone in the arena at the touch, when every other gesture
/// gave the touch up, or when the region's own claim took it.
///
/// See also:
///
///  * [PointerDownInput], which starts the touch.
///  * `DragInteraction.contendsWithControls`, a drag that waits for the
///    arena's slop until this arrives.
final class const PointerAcceptedInput({
  required super.time,
  required super.pointer,
}) extends TouchInput {
  /// Creates an acceptance of [pointer].
  this;

  @override
  InteractionInput _shifted(Offset offset) => this;
}

/// A tracked pointer ended without a release.
///
/// See also:
///
///  * [PointerUpInput], the end of a touch that lifts.
///  * [PointerCancelReason], why the touch ended.
final class const PointerCancelInput({
  required super.time,
  required super.pointer,

  /// Why it ended.
  required final PointerCancelReason reason,
}) extends TouchInput {
  /// Creates a cancel input.
  this;

  @override
  InteractionInput _shifted(Offset offset) => this;
}

/// The mouse moved over the region, or left it.
///
/// See also:
///
///  * `DwellInteraction`, which waits on a resting mouse.
///  * [PointerScrollInput], the other input of a mouse without a touch.
final class const PointerHoverInput({
  required super.time,

  /// Where the mouse is, in the region's coordinates.
  required final Offset position,

  /// Whether the mouse is over the region.
  required final bool inside,
}) extends InteractionInput {
  /// Creates a hover input.
  this;

  @override
  InteractionInput _shifted(Offset offset) => PointerHoverInput(
    time: time,
    position: position + offset,
    inside: inside,
  );
}

/// A scroll wheel or a trackpad scrolled over the region.
///
/// It reaches a region's interactions only when one of them
/// takes [InputKind.wheel]; the region then keeps the scroll from the
/// scroll views around it.
///
/// See also:
///
///  * [PointerHoverInput], the other input of a mouse without a touch.
///  * [AdjustInput], a value step asked for without a pointer.
final class const PointerScrollInput({
  required super.time,

  /// Where the pointer is, in the region's coordinates.
  required final Offset position,

  /// How far the content would scroll, in logical pixels: positive `dy`
  /// scrolls down, toward the end.
  required final Offset scrollDelta,

  /// What scrolled.
  final PointerDeviceKind kind = PointerDeviceKind.mouse,
}) extends InteractionInput {
  /// Creates a scroll input.
  this;

  @override
  InteractionInput _shifted(Offset offset) => PointerScrollInput(
    time: time,
    position: position + offset,
    scrollDelta: scrollDelta,
    kind: kind,
  );
}

/// The region was activated without a touch.
///
/// See also:
///
///  * [AdjustInput], a value step asked for without a touch.
///  * [ContextMenuInput], a context menu asked for without a pointer.
///  * `ActivationEvent`, what an interaction answers an activation with.
final class const ActivateInput({
  required super.time,

  /// Where it came from.
  @override final InputSource source = InputSource.keyboard,
}) extends InteractionInput {
  /// Creates an activation.
  this;

  @override
  InteractionInput _shifted(Offset offset) => this;
}

/// The region's value was asked to step without a touch: by a key or an
/// accessibility action.
///
/// See also:
///
///  * [ValueCommand], the steps it asks for.
///  * [ActivateInput], an activation without a touch.
///  * `AdjustValueIntent`, the intent a region turns into this input.
final class const AdjustInput({
  required super.time,

  /// The step asked for.
  required final ValueCommand command,

  /// Where it came from: the keyboard or accessibility.
  @override final InputSource source = InputSource.keyboard,
}) extends InteractionInput {
  /// Creates a value command.
  this;

  @override
  InteractionInput _shifted(Offset offset) => this;
}

/// The region was long pressed without a touch: by an assistive action.
///
/// UIKit: none, VoiceOver's double tap and hold passes a touch through,
/// which the region hears as one. Flutter: `SemanticsAction.longPress`,
/// TalkBack's long press.
///
/// See also:
///
///  * `LongPressInteraction`, which answers it as a recognized press and
///    its release.
///  * [ActivateInput], an activation without a touch.
final class const LongPressInput({
  required super.time,

  /// Where it came from.
  @override final InputSource source = InputSource.accessibility,
}) extends InteractionInput {
  /// Creates a long press without a touch.
  this;

  @override
  InteractionInput _shifted(Offset offset) => this;
}

/// The region was asked to dismiss what it shows without a touch: by an
/// assistive action.
///
/// UIKit: `accessibilityPerformEscape`, VoiceOver's two-finger scrub.
/// Flutter: `SemanticsAction.dismiss`.
///
/// See also:
///
///  * `CommandInteraction.onDismiss`, which answers it.
final class const DismissInput({
  required super.time,

  /// Where it came from.
  @override final InputSource source = InputSource.accessibility,
}) extends InteractionInput {
  /// Creates a dismissal without a touch.
  this;

  @override
  InteractionInput _shifted(Offset offset) => this;
}

/// The region was asked for its context menu without a pointer: a key of
/// `ContextMenuIntent.defaultShortcuts` or an app's own key for it.
///
/// UIKit: the context menu a hardware keyboard opens on the focused view.
/// Flutter: none; `ContextMenuIntent` in `package:apple_liquid_glass/motion/widgets.dart`
/// is the intent an input host turns into this input.
///
/// See also:
///
///  * [ActivateInput], an activation without a touch.
///  * `SecondaryClickInteraction`, which answers it.
final class const ContextMenuInput({
  required super.time,

  /// Where a menu opened for it anchors, in the region's coordinates: the
  /// centre of the region an input host was asked through.
  required final Offset position,
}) extends InteractionInput {
  /// Creates a request at [position].
  this;

  /// A key asked for it.
  @override
  InputSource get source => InputSource.keyboard;

  @override
  InteractionInput _shifted(Offset offset) =>
      ContextMenuInput(time: time, position: position + offset);
}

/// Package-internal moves of an [InteractionInput] into other coordinates.
@internal
extension InteractionInputInternal on InteractionInput {
  /// This input in coordinates whose origin lies at -[offset]: its position
  /// and a move's or a lift's region box move by [offset]; its global
  /// coordinates stay.
  InteractionInput shifted(Offset offset) => _shifted(offset);
}

/// Package-internal copies of a [PointerDownInput].
@internal
extension PointerDownInputInternal on PointerDownInput {
  /// This input with the region's facts replaced.
  PointerDownInput copyWith({
    Offset? position,
    Size? regionSize,
    PressReach? reach,
  }) => _copy(position: position, regionSize: regionSize, reach: reach);

  /// The same contact later, at [time]: a delivery held back, or a touch
  /// `Interaction.sequenced` hands on where the finger is then.
  ///
  /// It keeps [contactTime] and [scrollAxes], so timed reactions count from the
  /// touch and the scroll views around still hold it.
  PointerDownInput continued({
    required double time,
    Offset? position,
    Offset? globalPosition,
  }) => _copy(time: time, position: position, globalPosition: globalPosition);

  /// A fresh contact at [time] where a finger that slid onto another part
  /// is then: [contactTime] is [time] and no scroll view holds it.
  PointerDownInput handedOver({
    required double time,
    required Offset position,
    required Offset globalPosition,
  }) => _copy(
    time: time,
    position: position,
    globalPosition: globalPosition,
    contactTime: time,
    scrollAxes: const {},
  );

  PointerDownInput _copy({
    double? time,
    Offset? position,
    Size? regionSize,
    PressReach? reach,
    Offset? globalPosition,
    double? contactTime,
    Set<Axis>? scrollAxes,
  }) => PointerDownInput(
    time: time ?? this.time,
    pointer: pointer,
    position: position ?? this.position,
    regionSize: regionSize ?? this.regionSize,
    contactTime: contactTime ?? this.contactTime,
    reach: reach ?? this.reach,
    globalPosition: globalPosition ?? this.globalPosition,
    kind: kind,
    buttons: buttons,
    scrollAxes: scrollAxes ?? this.scrollAxes,
    contested: contested,
    gestureSettings: gestureSettings,
    textDirection: textDirection,
  );
}

/// Package-internal copies of a [PointerMoveInput].
@internal
extension PointerMoveInputInternal on PointerMoveInput {
  /// This input with the given fields replaced; [globalPosition] stays as
  /// it reads now.
  PointerMoveInput copyWith({
    double? time,
    Offset? position,
    Rect? regionBox,
  }) => PointerMoveInput(
    time: time ?? this.time,
    pointer: pointer,
    position: position ?? this.position,
    regionBox: regionBox ?? this.regionBox,
    globalPosition: globalPosition,
  );
}

/// Package-internal copies of a [PointerUpInput].
@internal
extension PointerUpInputInternal on PointerUpInput {
  /// This input with the given fields replaced; [globalPosition] and
  /// [globalVelocity] stay as they read now.
  PointerUpInput copyWith({
    Offset? position,
    Offset? velocity,
    Rect? regionBox,
  }) => PointerUpInput(
    time: time,
    pointer: pointer,
    position: position ?? this.position,
    regionBox: regionBox ?? this.regionBox,
    velocity: velocity ?? this.velocity,
    heldStill: heldStill,
    globalPosition: globalPosition,
    globalVelocity: globalVelocity,
  );
}
