import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_tuning.dart';

/// What a [SheetMotion] tells its host.
///
/// See also:
///
///  * `SheetMotion.drainEvents`, which hands them out.
sealed class const SheetEvent();

/// A settle picked detent [index]; [byUser] when a drag or a drag handle tap
/// picked it, not the app.
final class const SheetDetentChanged(
  /// The detent index, in the motion's ascending order.
  final int index, {

  /// Whether the user picked the detent.
  required final bool byUser,
}) extends SheetEvent {
  /// Creates the event.
  this;
}

/// A released drag dismisses the sheet.
final class const SheetDismissed() extends SheetEvent {
  /// Creates the event.
  this;
}

/// A released drag pulled a sheet that is not dismissible further down than 50
/// points, a quarter of the 200 it gives at most
/// ([SheetTuning.refusedPullExtent]); the sheet returns to its smallest detent.
final class const SheetDismissRefused() extends SheetEvent {
  /// Creates the event.
  this;
}
