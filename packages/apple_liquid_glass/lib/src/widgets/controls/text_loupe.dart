import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/raw.dart' show GlassTextLoupeDetails;

/// The loupe of a text or search field as iOS 27 draws it: the caret's line
/// magnified under the loupe's own glass ([GlassLens.loupe]), moved by its
/// field through [details].
///
/// The loupe of `GlassTextField`, `GlassSearchField`, `GlassTextView` and an
/// alert's text fields. A raw field's look raises it by giving [builder] to
/// its text:
///
/// ```dart
/// RawGlassTextField(
///   builder: (context, details) => details.text(
///     style: const TextStyle(fontSize: 17, color: ink),
///     cursorColor: brand,
///     scale: GlassTextScale.of(context),
///     loupeBuilder: GlassTextLoupe.builder,
///   ),
/// )
/// ```
///
/// It fills the overlay the loupe stands in: the magnified line
/// ([GlassMagnifier]) first, then the lens's glass over it, since a
/// magnifier shows what is drawn before it.
///
/// Fidelity. The size, the lift, the magnification and the motion are
/// iOS 27's (`TextLoupeMotion`), and so is the glass under
/// `LiquidGlassRenderer`, with the shadows `GlassLensShadows` draws over a
/// loupe. NEAR: iOS adds a faint white band inside the rim (alpha 0.08)
/// and a drop shadow of 0.005, not drawn here.
///
/// See also:
///
///  * [GlassTextLoupeDetails], what it is drawn from.
///  * [GlassMagnifier], the magnified line.
///  * `TextLoupeMotion`, which moves it.
class const GlassTextLoupe({
  /// The frames of the loupe's body and the magnification of its line.
  required final GlassTextLoupeDetails details,
  super.key,
}) extends StatelessWidget {
  /// Creates the loupe [details] describe.
  this;

  /// The loupe [details] describe, for a field's `loupeBuilder`: a tear-off
  /// of it is the same function at every build, where a closure is a new one.
  static Widget builder(BuildContext context, GlassTextLoupeDetails details) =>
      GlassTextLoupe(details: details);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      GlassMagnifier(
        frame: details.frame,
        lens: details.lens,
        origin: details.origin,
      ),
      GlassSurface.live(
        role: GlassRole.lens,
        glass: const Glass.clear(),
        lens: const GlassLens.loupe(),
        frame: details.frame,
        child: const SizedBox.expand(),
      ),
    ],
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<GlassTextLoupeDetails>('details', details),
    );
  }
}
