import 'package:meta/meta.dart';

/// What a frame did beyond its plan, counted where it happens.
///
/// A renderer adds one to a count each time it does that work, in debug and
/// profile builds; whoever reads the counts starts them again from zero.
@internal
abstract final class GlassWork {
  /// Image filters made.
  static int filters = 0;

  /// Pictures recorded for glass.
  static int pictures = 0;

  /// Repaints the frame's planner asked for.
  static int marks = 0;

  /// Those of [marks] asked after paint, which land a frame late: the glass
  /// shows its content where it is now and its silhouette, shadows and clip
  /// where they were for one frame.
  static int lateMarks = 0;
}
