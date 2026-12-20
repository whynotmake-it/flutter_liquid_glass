/// The edge of a popover that points at its source.
///
/// See also:
///
///  * `placePopover`, which picks one.
///  * `PopoverPlacement`, where the popover then stands.
enum GlassPopoverArrowDirection() {
  /// The popover sits above its source; the arrow points down.
  down,

  /// The popover sits below its source; the arrow points up.
  up,

  /// The popover sits to the right of its source; the arrow points left.
  left,

  /// The popover sits to the left of its source; the arrow points right.
  right;

  /// Every direction, so the popover may sit on any side of its source
  /// (UIKit `UIPopoverArrowDirection.any`).
  static const Set<GlassPopoverArrowDirection> any = {down, up, left, right};
}
