import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_entry.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_style.style.g.dart';

/// The look of a [GlassNavigationBar].
///
/// See also:
///
///  * [GlassNavigationBar], which wears it.
///  * [GlassBarItemStyle], the look of the bar's items.
///  * `GlassToolbarStyle`, the style of the toolbar.
@immutable
class const GlassNavigationBarStyle({
  /// Whether the bar draws as it does in light or in dark, whatever its page
  /// does: its titles, its items and their glass, its search field and its
  /// menus (SwiftUI `toolbarColorScheme`); the page's by default.
  ///
  /// It leaves the color of the status bar's text, which
  /// `CupertinoNavigationBar.brightness` sets, to the app
  /// (`SystemUiOverlayStyle`).
  ///
  /// The titles draw in it too, so a dark bar over a light page needs a
  /// [backgroundColor] for its large title to stand out from the page.
  final Brightness? brightness,

  /// A fill behind the bar (UIKit `backgroundColor` of the bar's
  /// appearance), which in a `GlassPageScaffold` reaches the top of the page,
  /// under the status bar; none by default, as iOS 27's bar shows the content
  /// under it through its edge effect.
  final Color? backgroundColor,

  /// The color of the titles; the label of [GlassTheme.colorsOf] by default.
  final Color? foregroundColor,

  /// The inline title's style: 17 points semibold by default.
  ///
  /// Its color does nothing: [foregroundColor] colors the title.
  ///
  /// Measured (bars passport, "Metrics").
  final TextStyle? titleTextStyle,

  /// The large title's style: 34 points bold by default.
  ///
  /// Its color does nothing: [foregroundColor] colors the title.
  ///
  /// Measured (bars passport, "Metrics").
  final TextStyle? largeTitleTextStyle,

  /// The look of the bar's items.
  final GlassBarItemStyle? itemStyle,

  /// The geometry of the bar's capsules and buttons; null for the window's,
  /// [GlassBarMetrics.navigation] or iPhone Duo's
  /// [GlassBarMetrics.tallNavigation] ([GlassNavigationBar.metricsOf]).
  ///
  /// The pages of a navigator share one bar, and each page's capsules stand
  /// at its own bar's metrics: a push to a page with other metrics changes
  /// the capsules into its own.
  ///
  /// The row keeps the window's height ([GlassNavigationBar.heightOf]) and
  /// its sides: capsules stand at its top and the title centers on them.
  ///
  /// Fidelity. Only the window's metrics are measured.
  final GlassBarMetrics? metrics,

  /// The glass of the bar's capsules; regular by default. Its tint fills
  /// every capsule; a prominent item's capsule keeps its own tint on the same
  /// glass.
  final Glass? glass,
}) extends GlassStyle<GlassNavigationBarStyle> with _$GlassNavigationBarStyle {
  /// Creates a style.
  this;
}
