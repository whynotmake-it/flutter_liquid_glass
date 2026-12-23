import 'package:apple_liquid_glass/src/motion/input/interaction.dart';
import 'package:apple_liquid_glass/src/motion/input/interaction_session.dart';

/// How a region takes part in a touch that may also scroll.
///
/// UIKit: a control (`UIControl`), content in a scroll view
/// (`delaysContentTouches`) or a gesture recognizer. SwiftUI: a button, a
/// tap in a scroll view, or a `DragGesture`. Flutter: no equivalent.
///
/// The role sets when an interaction hears a touch, and whether its claims
/// hold the touch.
enum InteractionRole() {
  /// Hears the touch at once outside a scroll view and
  /// [InteractionSession.scrollDelay] after contact inside one, or as soon as
  /// the finger drags along one of its [Interaction.dragAxes] that the scroll
  /// view does not scroll; its claims hold the touch against the scroll.
  ///
  /// Under an interaction that contends with controls
  /// (`PointerDownInput.contested`) only its recognition does.
  control,

  /// Hears the touch as a control does, but its claims are ignored: a
  /// scroll that starts later takes the touch.
  content,

  /// Hears the touch at contact; its claims hold the touch.
  gesture,

  /// Hears every pointer input of each touch on the region at once, at its
  /// stamp, outside the gesture arena: its claims are ignored, a gesture that
  /// takes the touch does not cancel it, and it hears the release or the
  /// platform's cancel however the arena decided.
  ///
  /// It hears every pointer it [Interaction.accepts], several at once. A region
  /// whose interactions only observe never joins the arena, so it blocks no
  /// gesture below or around it.
  ///
  /// Flutter: a `Listener`. UIKit: a gesture recognizer that recognizes
  /// simultaneously with every other and cancels no touch.
  observer,
}

/// Where an input came from: the device or the system path that sent it.
///
/// Every input (`InteractionInput.source`) and every event an interaction
/// raises (`InteractionEvent.source`) carries one. It is not what the input
/// is, which [InputKind] names: an activation comes from the keyboard or from
/// accessibility, a touch from a pointer.
enum InputSource() {
  /// A finger, a pen or the mouse.
  pointer,

  /// The keyboard.
  keyboard,

  /// An accessibility action.
  accessibility,
}

/// A step a keyboard key or an accessibility action asks of a value: what
/// a slider, a stepper or a page control does with the keys of
/// `AdjustValueIntent.defaultShortcuts`.
///
/// UIKit: `accessibilityIncrement` and `accessibilityDecrement`. Flutter:
/// a slider's adjustment intent.
enum ValueCommand() {
  /// One step up.
  increase,

  /// One step down.
  decrease,

  /// A larger step up, such as a page.
  increaseLarge,

  /// A larger step down, such as a page.
  decreaseLarge,

  /// To the smallest value.
  toMinimum,

  /// To the largest value.
  toMaximum,
}

/// Why a touch ended without a release.
enum PointerCancelReason() {
  /// The platform cancelled it.
  platform,

  /// Another gesture, such as a scroll, took it.
  taken,

  /// The region was disabled.
  disabled,
}
