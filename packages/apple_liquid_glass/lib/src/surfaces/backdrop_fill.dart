import 'package:apple_liquid_glass/src/surfaces/renderer_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What a renderer needs to fill a box with what lies under it seen through
/// a colour matrix, as iOS 27 draws a cell over a floating sheet's glass.
///
/// See also:
///
///  * [GlassBackdropFill], the widget that asks a renderer for the fill.
///  * `GlassRenderer.buildBackdropFill`, where a renderer draws it.
@immutable
final class const GlassBackdropFillDetails({
  /// The colour matrix, as [ColorFilter.matrix] takes it: four rows of five,
  /// over the red, green, blue and alpha of what lies under the box and 1.
  required final List<double> matrix,

  /// The colour a renderer that reads no backdrop fills the box with.
  required final Color fallback,

  /// How much of the fill shows, 0 to 1, or null for all of it: at 0 the box is
  /// left as it is and reads nothing, in between the matrix is that share of
  /// the way from the identity and the fallback that share of its opacity.
  ///
  /// Read it in a motion template (`MotionDriven`): a motion value keeps the
  /// fill following with no build.
  final ValueListenable<double>? strength,
}) {
  /// Describes a fill of what lies under the box through [matrix], or of
  /// [fallback] where the renderer reads no backdrop, at [strength].
  this;

  /// [matrix] [share] of the way from the identity.
  List<double> matrixAt(double share) => [
    for (var i = 0; i < 20; i++)
      _identity[i] + (matrix[i] - _identity[i]) * share,
  ];

  /// [fallback] at [share] of its opacity.
  Color fallbackAt(double share) =>
      fallback.withValues(alpha: fallback.a * share.clamp(0.0, 1.0));

  static const _identity = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  @override
  bool operator ==(Object other) =>
      other is GlassBackdropFillDetails &&
      listEquals(other.matrix, matrix) &&
      other.fallback == fallback &&
      identical(other.strength, strength);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(matrix), fallback, identityHashCode(strength));

  @override
  String toString() =>
      'GlassBackdropFillDetails(fallback: $fallback, matrix: $matrix, '
      'strength: $strength)';
}

/// A box filled with what lies under it seen through [matrix], drawn by the
/// renderer above (`GlassRenderer.buildBackdropFill`); a renderer that reads
/// no backdrop fills it with [fallback].
///
/// See also:
///
///  * [GlassBackdropFillDetails], what it hands the renderer.
///  * `GlassVibrantFill`, which fills so where the content sits on glass.
///  * [ColorFilter.matrix], the form of its colour matrix.
class const GlassBackdropFill({
  /// The colour matrix, as [ColorFilter.matrix] takes it.
  required final List<double> matrix,

  /// The colour where the renderer reads no backdrop.
  ///
  /// Resolve a `GlassDynamicColor` first (`GlassDynamicColor.resolve`): the
  /// renderer draws it as it is.
  required final Color fallback,

  /// How much of the fill shows ([GlassBackdropFillDetails.strength]).
  final ValueListenable<double>? strength,
  super.key,
}) extends StatelessWidget {
  /// A fill of what lies under the box through [matrix].
  this;

  @override
  Widget build(BuildContext context) =>
      GlassRendererScope.of(context).buildBackdropFill(
        context,
        GlassBackdropFillDetails(
          matrix: matrix,
          fallback: fallback,
          strength: strength,
        ),
      );
}
