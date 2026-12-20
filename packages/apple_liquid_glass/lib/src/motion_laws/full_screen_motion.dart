import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_tuning.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show MotionAnimation;

/// A full-screen presentation's slide: [progress] runs from 0, the page
/// below the screen, to 1, the page covering it.
///
/// UIKit's `coverVertical` presentation and dismissal: a critically damped
/// spring of response 0.344, the sheet's.
///
/// Fitted to the iOS 27.2 simulator (presentation-api passport,
/// "Full-screen slide, frame by frame"). NEAR: UIKit cuts it at 0.5 s a
/// point short of its end; this one runs on to rest within a tenth of a
/// point.
///
/// See also:
///
///  * `SheetMotion`, the sheet's motion on the same spring.
final class FullScreenMotion({
  required double height,
  MotionAnimation? openAnimation,
  super.clock,
}) extends PresentedProgress {
  /// Creates the motion of a page [height] points tall that is not shown
  /// yet, on [clock].
  ///
  /// It opens and leaves on [openAnimation]; null takes the sheet's spring,
  /// UIKit's `coverVertical`.
  this
    : super(
        openAnimation: openAnimation ?? SheetTuning.spring,
        restDistance: () => MotionRest.scale(height),
      );

  @override
  bool get needsFullFrameRate => true;
}
