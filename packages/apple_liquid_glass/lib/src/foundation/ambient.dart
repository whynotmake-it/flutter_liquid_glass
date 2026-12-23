import 'package:apple_liquid_glass/src/foundation/colors.dart';
import 'package:apple_liquid_glass/src/foundation/theme.dart';
import 'package:apple_liquid_glass/src/foundation/typography.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// [child] with its default text and icons in the label color of its
/// traits: `Text` and `Icon` resolve no dynamic color, so a subtree whose
/// brightness, contrast or level differs from its parent's would draw the
/// parent's label without it. Where [colored] is false the text and icons
/// keep the color around them.
@internal
class const GlassAmbientStyle({
  required final Widget child,
  final bool colored = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = colored ? GlassTheme.colorsOf(context).label : null;
    return IconTheme.merge(
      data: IconThemeData(color: label),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: label),
        child: child,
      ),
    );
  }
}

/// The color a glyph drawn in place of an `Icon` paints with: [color], or
/// the color of the icons around it, at their opacity as `Icon` applies it.
@internal
Color glyphColorOf(BuildContext context, [Color? color]) {
  final theme = IconTheme.of(context);
  final base = color ?? theme.color!;
  final opacity = theme.opacity ?? 1;
  return opacity == 1 ? base : base.withValues(alpha: base.a * opacity);
}

/// [child] with the default text and icons of a place: the body role in the
/// label color of its traits, merged over the text style around it, at the
/// body's text size.
///
/// It lays the role's size and font, not the axes [GlassTextScale.resolve]
/// draws for one weight and size, so a `Text` the app draws below in its
/// own weight or size draws in it.
///
/// Laid wherever an input of it changes: the root, a nested `GlassTheme`
/// that sets the label, the body role or the font, and a presentation's
/// boundary, which first resets the style a portal's content would inherit
/// from the control it opened from.
@internal
class const GlassPlaceStyle({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const role = GlassTextRole.body;
    return GlassTextScale.of(context, role: role).apply(
      DefaultTextStyle.merge(
        style: GlassTheme.textStyleOf(context, role),
        child: GlassAmbientStyle(child: child),
      ),
    );
  }
}

/// [child] with a component's own text [style] over the default text of its
/// place, its dynamic color resolved; [child] as it is where [style] is
/// null.
///
/// Like the place's, the style carries no axes drawn for one weight and
/// size, since the text below is the app's.
@internal
class const GlassLookText({
  required final TextStyle? style,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = this.style;
    if (style == null) return child;
    return DefaultTextStyle.merge(
      style: style.copyWith(
        color: GlassDynamicColor.maybeResolve(style.color, context),
      ),
      child: child,
    );
  }
}
