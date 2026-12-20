import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Says that [color] is what lies under the glass in [child], so the glass
/// reads nothing of the screen: no copy, no pass, no blur.
///
/// `GlassMaterialScope.opaque` says it for an opaque card, and
/// `GlassPresentationBoundary` resets it for a presentation's content.
/// `GlassListRow` says it for its `trailing` control alone, in a section and
/// with no `onPressed`: nothing but the card lies under that control, and the
/// control keeps the card's material. A translucent [color] reads the screen
/// as usual, and so does a null one.
///
/// See also:
///
///  * `GlassSurface`, the glass it saves a read for.
///  * `GlassMaterialScope.opaque`, the public way to say it.
@internal
class const GlassSolidBackdrop({
  /// The color under the glass, or null to read the screen.
  required final Color? color,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Creates the scope.
  this;

  /// The color under the glass at [context], or null to read the screen.
  static Color? colorOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSolidBackdrop>()?.color;

  @override
  bool updateShouldNotify(GlassSolidBackdrop oldWidget) =>
      color != oldWidget.color;
}
