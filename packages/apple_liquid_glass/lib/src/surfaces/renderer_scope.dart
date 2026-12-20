import 'package:apple_liquid_glass/src/surfaces/flat.dart';
import 'package:apple_liquid_glass/src/surfaces/renderer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Sets the [GlassRenderer] that draws every glass surface, group and
/// scroll edge below it.
///
/// An app usually gets one from its root widget, `GlassScope` in the `liquid`
/// library; this scope sets a renderer of its own, or another one for a
/// subtree. Without a scope above, controls draw flat: the flat renderer
/// fills each surface by its role and reads no backdrop.
///
/// A surface depends on the renderer only: changing it rebuilds the
/// surfaces, which keep their content and its state. A presentation carries
/// the renderer of where it was shown: the renderer says how glass draws,
/// not where.
///
/// See also:
///
///  * [GlassRenderer], what it sets.
///  * `GlassScope`, an app's root, which sets one with the theme.
class const GlassRendererScope({
  /// The renderer of the glass below.
  required final GlassRenderer renderer,
  required super.child,
  super.key,
}) extends InheritedTheme {
  /// Draws the glass in [child] with [renderer].
  this;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      GlassRendererScope(renderer: renderer, child: child);

  /// The renderer at [context], or the flat renderer without a scope above.
  static GlassRenderer of(BuildContext context) =>
      maybeOf(context) ?? const FlatGlassRenderer();

  /// The renderer at [context], or null without a scope above.
  static GlassRenderer? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<GlassRendererScope>()
      ?.renderer;

  @override
  bool updateShouldNotify(GlassRendererScope oldWidget) =>
      renderer != oldWidget.renderer;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<GlassRenderer>('renderer', renderer));
  }
}
