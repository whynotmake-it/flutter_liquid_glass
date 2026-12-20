/// The shade of a scroll indicator (UIKit's `UIScrollView.IndicatorStyle`).
enum GlassScrollIndicatorShade() {
  /// Follows the interface brightness: dark on light, light on dark.
  automatic,

  /// A dark translucent indicator (`rgba(0, 0, 0, 0.5)`), UIKit's `.black`.
  dark,

  /// A light translucent indicator (`rgba(255, 255, 255, 0.5)`), UIKit's
  /// `.white`.
  light,
}
