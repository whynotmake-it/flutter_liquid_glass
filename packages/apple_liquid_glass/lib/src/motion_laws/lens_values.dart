import 'package:apple_liquid_glass/src/motion_laws/lens_motion.dart';
import 'package:meta/meta.dart';

/// A slot the lens can rest in: its center and width along the track.
@immutable
final class const LensSlot({
  /// The slot's center along the track.
  required final double center,

  /// The slot's width along the track.
  required final double width,
}) {
  /// Creates a slot.
  this;

  @override
  bool operator ==(Object other) =>
      other is LensSlot && other.center == center && other.width == width;

  @override
  int get hashCode => Object.hash(center, width);

  @override
  String toString() => 'LensSlot($center, $width)';
}

/// What a [LensMotion] tells its host.
sealed class const LensEvent();

/// The selection changed to [index].
final class const LensSelected(
  /// The selected slot.
  final int index,
) extends LensEvent {
  /// Creates the event.
  this;
}
