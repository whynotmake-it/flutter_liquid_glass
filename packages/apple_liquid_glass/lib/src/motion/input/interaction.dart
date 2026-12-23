import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/input/interaction_event.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_values.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/painting.dart';

part 'package:apple_liquid_glass/src/motion/input/interaction_relations.dart';

/// A kind of input an [Interaction] takes ([Interaction.takes]).
enum InputKind() {
  /// Touches, the mouse and the stylus: [PointerDownInput] and the inputs
  /// of its touch.
  pointer,

  /// The scroll wheel and the trackpad's scrolls, as [PointerScrollInput]s.
  wheel,

  /// Space, Enter and the accessibility tap, as [ActivateInput]s.
  activation,

  /// The value keys of `AdjustValueIntent.defaultShortcuts` and the
  /// accessibility increase and decrease, as [AdjustInput]s.
  adjustment,

  /// A request for the context menu that comes without a pointer (the keys
  /// of `ContextMenuIntent.defaultShortcuts`), as a [ContextMenuInput].
  contextMenu,

  /// The accessibility long press, as a [LongPressInput].
  longPress,

  /// The accessibility dismiss (`SemanticsAction.dismiss`, the escape
  /// gesture of VoiceOver), as a [DismissInput].
  dismiss,
}

/// One way a region answers input, such as a press, a long press, a drag,
/// a tap, a dwell or a followed pointer, without widgets, clocks or I/O.
///
/// UIKit: a `UIGestureRecognizer` or a control's tracking. SwiftUI: a
/// `Gesture`. Flutter: a `GestureRecognizer` that does not join the arena
/// by itself.
///
/// An interaction is made once by its owner, like a recognizer, and keeps
/// the state of the touch it follows. Every input carries its own time, so
/// an interaction replays recorded input exactly.
///
/// See also:
///
///  * `InteractionSession`, which decides what each interaction of a region
///    hears.
///  * [InteractionUpdate], what an interaction answers an input with.
///  * `InputRegion`, the widget that runs interactions over its box.
abstract class Interaction({
  /// How the interaction takes part in a touch that may also scroll.
  final InteractionRole role = InteractionRole.gesture,
}) {
  /// Creates an interaction with [role].
  this;

  /// Whether the interaction takes a touch that starts with [down]; none
  /// when it does not take [InputKind.pointer].
  bool accepts(PointerDownInput down) =>
      takes.contains(InputKind.pointer) && down.buttons == kPrimaryButton;

  /// The kinds of input that reach this interaction, the same for its
  /// life, as `ScrollBehavior.dragDevices` names the devices that drag.
  ///
  /// A region none of whose interactions takes [InputKind.pointer] is not
  /// hit, its child included, so a touch reaches what lies under it: a
  /// target that only the keyboard and accessibility reach, such as a
  /// sheet's drag handle over the sheet's content, which the sheet's own drag
  /// answers. An `InputZones` host whose interactions take none lets a
  /// touch between its zones through. An interaction that declines every
  /// touch while what its region covers stays hit (a wheel's scroll view)
  /// takes pointers and answers [accepts] with false instead.
  ///
  /// While an interaction of a region takes [InputKind.wheel], the region
  /// keeps the scroll wheel from the scroll views around it.
  Set<InputKind> get takes => const {InputKind.pointer};

  /// Whether a touch presses the region through this interaction; the
  /// region is `WidgetState.pressed` while one does.
  bool get pressed => false;

  /// Whether this interaction drags; the region is `WidgetState.dragged`
  /// while one does.
  bool get dragged => false;

  /// Whether this interaction takes touches from the controls inside its
  /// region: below it, a control's claims do not hold a touch
  /// ([PointerDownInput.contested]), so this one can take the touch once the
  /// finger travels, as a sheet's pan does from a button, unless the control
  /// recognizes its gesture first.
  bool get contendsWithControls => false;

  /// The axes along which the interaction follows a dragging finger from its
  /// first move, as a slider's thumb, a switch's knob or a segmented
  /// control's lens does; none by default.
  ///
  /// A control or content held back for a scroll view
  /// (`InteractionSession.scrollDelay`) hears the touch as soon as the finger
  /// has travelled `InteractionSession.panHysteresis` along one of them that no
  /// scroll view around scrolls, and farther along it than across: no scroll
  /// view can take that drag, so nothing waits on one. A gesture around the
  /// scroll view that takes a longer drag, such as the content swipe back of
  /// a page, then finds the touch held.
  ///
  /// UIKit: a slider's pan along its track begins at its 10 point
  /// hysteresis, before the 30 points of the navigation controller's content
  /// swipe (measured: slider passport, "Spec"; navigation pages passport,
  /// "Which recognizer drives the interactive pop"), and a scroll view holds
  /// its content's touches back only until its own pan fails (scroll API
  /// passport, "Gesture recognizers"), as a segmented control owns a touch
  /// after 0.15 s or once it drags across the list past the slop (segmented
  /// control passport, "morph"). That the drag must go farther along than
  /// across is not measured.
  ///
  /// A `DragInteraction` follows its axis, or both axes when it is free.
  Set<Axis> get dragAxes => const {};

  /// Answers [input].
  InteractionUpdate handle(InteractionInput input);

  /// The time of its next timed reaction, or null.
  double? get nextDue => null;

  /// Runs its timed reactions due by [time].
  InteractionUpdate advance(double time) => InteractionUpdate.none;

  /// This interaction, or [other] if this one fails before it recognizes:
  /// [other] waits, across touches while this one is undecided, and then
  /// replays the pointer input it missed.
  ///
  /// Input without a touch, as Space, Enter or a screen reader's tap, goes to
  /// this interaction, and to [other] only after a touch that failed this one.
  Interaction exclusively(Interaction other) => _Exclusive(this, other);

  /// This interaction, and once it recognizes, [next] too: [next] hears the
  /// rest of the touch from a down at the moment this one recognized, where the
  /// finger is then.
  ///
  /// The down continues the touch: its [PointerDownInput.contactTime] is the
  /// touch's, so a timed reaction of [next] counts from when the finger
  /// touched. A hold that opens a menu hands the finger on to the menu's rows
  /// this way, with `InputPort.forward` as [next].
  Interaction sequenced(Interaction next) => _Sequenced(this, next);
}
