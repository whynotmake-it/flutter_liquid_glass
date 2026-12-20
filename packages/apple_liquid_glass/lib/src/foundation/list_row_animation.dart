/// How a list row that is deleted leaves, and one that is inserted
/// arrives, while the rows around them make room.
///
/// UIKit: `UITableView.RowAnimation`. SwiftUI: a `List`'s default
/// transitions. Flutter: `SliverAnimatedList`'s builders.
///
/// See also:
///
///  * `ListRowPlanner`, which plans the rows' changes with one.
enum GlassListRowAnimation() {
  /// [bottom] for a deleted row and [top] for an inserted one, as UIKit's
  /// `.automatic`.
  automatic,

  /// The row fades out, or in, where it stands.
  fade,

  /// The row slides off to the right edge, or in from it, and fades.
  right,

  /// The row slides off to the left edge, or in from it, and fades.
  left,

  /// A deleted row slides up one row with the rows below it, which cover
  /// it; an inserted one slides down from one row up.
  top,

  /// A deleted row stays and the rows below slide up over it, or fades
  /// where no row is below it (the last row; not captured); an inserted
  /// one slides up from one row down (not captured; mirrors [top]).
  bottom,

  /// The row moves half a row up and fades, or comes from half a row up
  /// and fades in.
  middle,

  /// The row goes or comes at once; the others still move.
  none,
}
