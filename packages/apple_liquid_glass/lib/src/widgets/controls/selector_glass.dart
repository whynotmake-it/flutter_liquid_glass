import 'package:apple_liquid_glass/src/raw/selector_values.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassRole;

/// The body of a glass selector, a part of its look a raw selector's
/// builder may keep: its track or bar as glass of [role], tinted [color],
/// at the frames the selector's motion gives it, filling its box.
///
/// `GlassSegmentedControl` draws it as a [GlassRole.track] and `GlassTabBar`
/// as a [GlassRole.bar]; put it under the details' `items`.
///
/// See also:
///
///  * [GlassSelectorLens], the lens over the items.
///  * `RawGlassSelector`, whose builder may keep it.
class const GlassSelectorBody({
  /// The selector, as its raw core describes it.
  required final GlassSelectorDetails details,

  /// The role of the body's glass: a segmented control's track or a tab
  /// bar's bar.
  final GlassRole role = GlassRole.track,

  /// The body's tint, resolved, or null for none.
  final Color? color,
  super.key,
}) extends StatelessWidget {
  /// Draws the body of the selector [details] describes.
  this;

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    role: role,
    glass: Glass.regular(tint: color),
    frame: details.body,
    child: const SizedBox.expand(),
  );
}

/// The lens of a glass selector, a part of its look a raw selector's
/// builder may keep: UIKit's lifted lens ([GlassLens.selection]) that a
/// finger drags across the items, where the selector's motion puts it,
/// bending the items under it as the renderer shows content.
///
/// Pass it as the lens of the details' `items`.
///
/// See also:
///
///  * [GlassSelectorBody], the body under the items.
///  * `RawGlassSelector`, whose builder may keep it.
///  * [GlassSelectorDetails.items], which takes it.
class const GlassSelectorLens({
  /// The selector, as its raw core describes it.
  required final GlassSelectorDetails details,

  /// The lens's tint, resolved, or null for none.
  final Color? color,
  super.key,
}) extends StatelessWidget {
  /// Draws the lens of the selector [details] describes.
  this;

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    role: GlassRole.lens,
    lensContent: details.lensContent,
    glass: Glass.regular(tint: color),
    frame: details.lens,
    child: const SizedBox.expand(),
  );
}
