/// When a tab bar minimizes to its selected tab while the content under it
/// scrolls.
///
/// UIKit: `UITabBarController.MinimizeBehavior`. SwiftUI:
/// `TabBarMinimizeBehavior`.
///
/// See also:
///
///  * `ScrollAway`, the interaction the scrolling behaviors run.
///  * `TabBarMinimizeMotion`, the motion of the bar that takes one.
enum GlassTabBarMinimizeBehavior() {
  /// The platform's default for the context.
  ///
  /// UIKit minimizes a bar only when its layout allows it, it stands pinned to
  /// an edge and the behavior is [onScrollDown] or [onScrollUp], so this never
  /// minimizes, as [never].
  ///
  /// Measured on the iOS 27.2 iPhone simulator (tab-bar-minimize passport,
  /// "Spec - automatic and scroll to top").
  automatic,

  /// The bar never minimizes.
  never,

  /// The bar minimizes when the content scrolls down.
  ///
  /// It expands at the content's top end, on a tap and when the content is
  /// pushed past its far end; a scroll back up in the middle of the content
  /// leaves it minimized, as iOS 27 does.
  onScrollDown,

  /// The bar minimizes when the content scrolls up, mirroring
  /// [onScrollDown]; for content aligned to the bottom (a chat).
  onScrollUp;

  /// Whether a bar with this behavior minimizes at all.
  bool get minimizes => this == onScrollDown || this == onScrollUp;
}
