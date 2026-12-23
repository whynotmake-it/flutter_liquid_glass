import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_interaction.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:meta/meta.dart';

/// The tuning of a selection lens, after a UIKit control.
///
/// [segmented] and [tabBar] share the travel and lift springs and differ in
/// when they react, how far the lens lifts and how strongly it deforms.
///
/// Fidelity: a value from another source says so on itself.
///
/// Fitted to frame-by-frame recordings of `UISegmentedControl` and
/// `UITabBar` on iOS 27: [segmented] and [tabBar] (lens-and-flex passport,
/// "Spec").
@internal
class const LensTuning({
  /// Whether a touch selects on contact (tab bar) or on release
  /// (segmented control).
  required final bool selectsOnPointerDown,

  /// How many pixels the lens widens while lifted.
  required final double liftWidth,

  /// How many pixels the lens grows taller while lifted.
  required final double liftHeight,

  /// Seconds a tapped lens stays lifted, counted from the start of the
  /// lift.
  required final double hangTime,

  /// Additional hang time per pixel of travel beyond
  /// [hangReferenceDistance].
  required final double hangTimePerPixel,

  /// Whether [hangTime] counts from the touch that selected rather than
  /// from the start of the lift; the segmented control lands a fixed time
  /// after the release whatever the input latency.
  required final bool hangFromTouch,

  /// The spring that carries the deformation toward its target.
  ///
  /// The targets follow the movement law of iOS 27 for a loupe of the lens's
  /// size ([FlexSpec.loupeForSize] of the resting lens, or of the fully lifted
  /// one while it is lifted).
  ///
  /// Measured on an iPhone 16 Pro (lens-and-flex passport, "Spec").
  required final Spring presentationSpring,

  /// The spring that makes a dragged lens follow the finger, and under
  /// Reduce Motion its [Spring.reduced] form.
  required final Spring followSpring,

  /// The rubber band past the first and last slots, in `RubberBand`'s
  /// terms: a lens dragged past an end slot travels at most dimension pixels
  /// beyond it.
  ///
  /// Inside the slots the lens follows the finger's travel since the touch one
  /// to one, in the control's own coordinates; a flexing control
  /// ([chromeFlexes]) scales and shifts the lens with it on top of that.
  required final ({double dimension, double coefficient}) rubberBand,

  /// Seconds between a touch on the selected item and the start of its
  /// lift, counted from the touch's own time stamp: delivery, then UIKit
  /// setting the lift up on the main thread.
  ///
  /// Fitted to an iPhone 16 Pro's presses on the selected item (tab-bar
  /// passport, "Spec - motion"; segmented-control passport, "Spec").
  required final double pressDelay,

  /// The shortest time, in seconds from the touch, a pressed selected
  /// lens stays lifted.
  final double pressHang = 0.25,

  /// Seconds between the release of a held lens and the start of its
  /// travel to the chosen slot and of its landing, counted from the
  /// release's own time stamp: a release sets nothing up, so the travel
  /// follows UIKit's delivery and begin frame, as the glass button's return
  /// does 26 ms after the release.
  ///
  /// Fitted to the segmented control's device drags (segmented-control
  /// passport, "Spec").
  final double releaseDelay = 0.03,

  /// The spring that carries the lens between slots after a tap.
  ///
  /// Its [Spring.reduced] form carries the lens under Reduce Motion, and the
  /// lens travels on the spring itself where it has none; a reduced form of
  /// [Spring.immediate] does not travel, the selection appearing on the new
  /// slot. UITabBar keeps moving its selection under
  /// Reduce Motion on dampingRatio 0.9, response 0.2, for taps and scrubs
  /// alike. UISegmentedControl disables its sliding selection: each segment
  /// shows its own, so the selection appears on the new segment and a press on
  /// the selected one neither lifts nor drags it. Whether the segment's
  /// selection fades in is not recorded (it appears at once here).
  ///
  /// Fitted to an iPhone 16 Pro and the simulator: 0.401 / 0.856 (lens-and-flex
  /// passport, "Spec"). Measured: the Reduce Motion springs (states passport,
  /// "Reduce Motion").
  final Spring travelSpring = const Spring.response(0.401, dampingRatio: 0.856),

  /// The spring that lifts and lands the lens and resizes it between
  /// slots of different widths.
  final Spring liftSpring = const Spring.response(0.25),

  /// Seconds between a tap's selection and the start of the motion, counted
  /// from the touch's own time stamp.
  ///
  /// UIKit delivers the touch 10 to 25 ms after its stamp, then sets the lift
  /// up on the main thread, and the lens moves from the frame after that; a
  /// touch on the selected item shows the same setup before its [pressDelay].
  /// The segmented control counts from the release that selects.
  ///
  /// Fitted to an iPhone 16 Pro's taps (tab-bar passport, "Spec - motion";
  /// segmented-control passport, "Spec").
  final double startDelay = 0.02,

  /// Seconds by which the deformation switches to its lifted response
  /// before the visible lift starts and before the visible landing.
  final double flagLead = 0.025,

  /// The travel distance at which [hangTime] applies unchanged.
  final double hangReferenceDistance = 70,

  /// Whether the whole control flexes under a finger: UIKit's dynamic flex
  /// of the control's size ([FlexInteraction], spec
  /// [FlexSpec.forSize]), fed the finger's travel since the touch.
  ///
  /// The control grows by the spec's lift points along its long side, its short
  /// side in proportion; a dragging finger stretches it along the drag, narrows
  /// it across by as much and shifts it after the finger, four times as far per
  /// point the finger travels beyond the control's edge. The flex follows the
  /// finger on the spec's tracking spring and returns on its scale spring.
  ///
  /// The floating UITabBar flexes so (62 pt tall: 14.14 pt of growth, a
  /// stretch threshold of 8793, springs 0.314 / 0.625 and 0.36 / 0.6). The
  /// lens shows the bar's shift, so it follows the finger one to one.
  ///
  /// Measured on an iPhone 16 Pro (lens-and-flex passport, "Spec").
  final bool chromeFlexes = false,

  /// Seconds between a touch and the start of the control's flex
  /// ([chromeFlexes]), counted from the touch's own time stamp: the bar
  /// swells on the frame its lens starts, after UIKit's delivery and its
  /// main-thread setup of the lift ([startDelay]).
  ///
  /// Fitted to an iPhone 16 Pro's touches (tab-bar passport, "Spec -
  /// motion").
  final double chromeLag = 0.02,

  /// Seconds between the release of a touch and the return of the control's
  /// flex, counted from the release's own time stamp, when the release does not
  /// land a held lens ([chromeLandingLag]); the flex never returns before it
  /// starts.
  ///
  /// A release that leaves the lens to its hang sets nothing up, so the bar
  /// follows UIKit's delivery and begin frame, as the segmented control's
  /// travel does ([releaseDelay]). A touch shorter than the two lags apart does
  /// not swell the bar (unmeasured).
  ///
  /// Fitted to an iPhone 16 Pro's taps (tab-bar passport, "Spec - motion").
  final double chromeReleaseLag = 0.02,

  /// Seconds between a release that lands a held lens and the return of the
  /// control's flex, counted from the release's own time stamp: such a release
  /// sets the lens's landing up on the main thread, and the bar returns on the
  /// frame the lens starts landing, as it swells on the frame the lens lifts
  /// ([chromeLag]).
  ///
  /// A release during a tap's hang ([hangTime], [pressHang]) sets nothing up
  /// ([chromeReleaseLag]).
  ///
  /// Fitted to an iPhone 16 Pro's releases (tab-bar passport, "Spec -
  /// motion").
  final double chromeLandingLag = 0.02,

  /// Whether a dragged lens stops at a slot it cannot select, and a release
  /// beyond that slot keeps the selection.
  ///
  /// UISegmentedControl's lifted lens stops with its center on the boundary
  /// of a disabled segment while the finger goes on, and a release across
  /// the disabled segment selects nothing. The tab bar's lens was not
  /// dragged across a disabled tab.
  ///
  /// Measured on the iOS 27.2 simulator (segmented-api passport, "Dragging the
  /// lens toward a disabled segment").
  final bool stopsAtUnselectable = false,
}) {
  /// Creates a tuning from explicit values.
  this;

  /// The lens of a UISegmentedControl.
  static const segmented = LensTuning(
    selectsOnPointerDown: false,
    liftWidth: 24,
    liftHeight: 16,
    hangTime: 0.25,
    hangTimePerPixel: 0,
    hangFromTouch: true,
    presentationSpring: Spring.response(0.442, dampingRatio: 0.582),
    travelSpring: Spring.response(
      0.401,
      dampingRatio: 0.856,
      reduced: Spring.immediate,
    ),
    followSpring: Spring.response(0.225),
    rubberBand: (dimension: 12, coefficient: RubberBand.defaultCoefficient),
    pressDelay: 0.047,
    releaseDelay: 0.024,
    startDelay: 0.04,
    stopsAtUnselectable: true,
  );

  /// The lens of a floating UITabBar.
  static const tabBar = LensTuning(
    selectsOnPointerDown: true,
    liftWidth: 16,
    liftHeight: 16,
    hangTime: 0.215,
    hangTimePerPixel: 0.000274,
    hangFromTouch: false,
    presentationSpring: Spring.response(0.5, dampingRatio: 0.73),
    travelSpring: Spring.response(
      0.401,
      dampingRatio: 0.856,
      reduced: _tabBarReducedSpring,
    ),
    followSpring: Spring.response(
      0.271,
      dampingRatio: 0.803,
      reduced: _tabBarReducedSpring,
    ),
    rubberBand: (dimension: 4.55, coefficient: 0.95),
    pressDelay: 0.05,
    startDelay: 0.045,
    chromeFlexes: true,
    chromeLag: 0.0465,
    chromeReleaseLag: 0.0185,
    chromeLandingLag: 0.035,
  );

  static const _tabBarReducedSpring = Spring.response(0.2, dampingRatio: 0.9);
}
