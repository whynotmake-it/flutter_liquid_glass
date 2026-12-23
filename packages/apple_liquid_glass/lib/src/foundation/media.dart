import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:apple_liquid_glass/src/foundation/keyboard.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// The place nearest to [length] that lies on a device pixel of a view with
/// [devicePixelRatio] of them per logical pixel.
///
/// A page that moves by whole device pixels draws each frame as it does at
/// rest, and the glass on it moves along as it was drawn.
@internal
double onDevicePixels(double length, double devicePixelRatio) =>
    (length * devicePixelRatio).roundToDouble() / devicePixelRatio;

/// What a glass overlay reads of the screen's insets.
abstract final class GlassInsets() {
  /// The safe area at [context] with its bottom grown to the keyboard's
  /// height in this frame where the keyboard stands higher
  /// ([GlassKeyboard.heightOf]).
  static EdgeInsets paddingAboveKeyboardOf(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return padding.copyWith(
      bottom: math.max(padding.bottom, GlassKeyboard.heightOf(context)),
    );
  }

  /// The insets a menu, popover or other floating layer keeps clear in the box
  /// whose `MediaQuery` [context] reads, the overlay it is laid out in: the
  /// safe area above the keyboard ([paddingAboveKeyboardOf]).
  ///
  /// A layer shown from a split view's column passes its overlay's context, as
  /// the column's `MediaQuery` describes the column. On a view that a hinge or
  /// fold splits (`MediaQueryData.displayFeatures`), they also keep the layer
  /// on the part of the view closest to [anchorPoint], its source's center in
  /// global coordinates, as `DisplayFeatureSubScreen` keeps a dialog to one
  /// part; without [anchorPoint], or with one on the band, on the left part, or
  /// the lower one where the band runs across, as UIKit does on the iPhone Duo
  /// half open in either reading direction (fold passport).
  ///
  /// A window's buttons are not in the padding (`GlassWindowControls`), so
  /// a layer may reach the first row beside them.
  static EdgeInsets overlayPaddingOf(
    BuildContext context, {
    Offset? anchorPoint,
  }) {
    return GlassMediaQueryDataInternal.onSubScreenOf(
      context,
      paddingAboveKeyboardOf(context),
      anchorPoint: anchorPoint,
    );
  }

  /// The band that a hinge, or a fold half open, splits the view at [context]
  /// at from top to bottom with room on both sides, the leftmost if there are
  /// several, or null: the band UIKit puts a split view's border on and a sheet
  /// beside on the iPhone Duo half open (fold passport).
  ///
  /// A band across the view, or at its edge, splits nothing here.
  ///
  /// [context] rebuilds when the view's display features or size change.
  static Rect? verticalBandOf(BuildContext context) => _verticalBandIn(
    MediaQuery.displayFeaturesOf(context),
    MediaQuery.sizeOf(context),
  );
}

// The band of [features] that splits a view of [size] from top to bottom
// ([GlassInsets.verticalBandOf]).
Rect? _verticalBandIn(List<DisplayFeature> features, Size size) {
  Rect? band;
  for (final feature in features) {
    final bounds = feature.bounds;
    final separates =
        (feature.type == DisplayFeatureType.fold ||
            feature.type == DisplayFeatureType.hinge) &&
        (bounds.shortestSide > 0 ||
            feature.state == DisplayFeatureState.postureHalfOpened);
    if (!separates || bounds.height <= bounds.width) continue;
    if (bounds.left <= 0 || bounds.right >= size.width) continue;
    if (band == null || bounds.left < band.left) band = bounds;
  }
  return band;
}

/// Package-internal reads of [MediaQueryData] behind [GlassInsets].
@internal
extension GlassMediaQueryDataInternal on MediaQueryData {
  /// The band of [GlassInsets.verticalBandOf] in this data.
  Rect? get verticalBand => _verticalBandIn(displayFeatures, size);

  /// The bottom padding as it stands with no keyboard: Flutter takes the part
  /// of the padding a keyboard covers out of it, and this gives that part back,
  /// never past the view padding.
  ///
  /// What a container that rewrites the view insets for its content, or a bar
  /// that rides on the keyboard, keeps under the keyboard.
  double get bottomPaddingWithoutKeyboard => math.max(
    padding.bottom,
    math.min(viewPadding.bottom, padding.bottom + viewInsets.bottom),
  );

  /// [insets] grown, on the view at [context] where a hinge or fold splits
  /// it (`MediaQueryData.displayFeatures`), to keep what lies inside them
  /// on the part of the view closest to [anchorPoint], in global
  /// coordinates, as `DisplayFeatureSubScreen` keeps a dialog to one part:
  /// without [anchorPoint], or with one on the band, the part holding the
  /// view's bottom left corner.
  ///
  /// [context] rebuilds when the view's display features or size change.
  static EdgeInsets onSubScreenOf(
    BuildContext context,
    EdgeInsets insets, {
    Offset? anchorPoint,
  }) => onSubScreenIn(
    insets,
    size: MediaQuery.sizeOf(context),
    displayFeatures: MediaQuery.displayFeaturesOf(context),
    anchorPoint: anchorPoint,
  );

  /// [onSubScreenOf] for a box of [size] at the view's origin, on a view
  /// with [displayFeatures]: what a render object that learns its anchor
  /// in layout picks from.
  static EdgeInsets onSubScreenIn(
    EdgeInsets insets, {
    required Size size,
    required List<DisplayFeature> displayFeatures,
    Offset? anchorPoint,
  }) {
    if (displayFeatures.isEmpty) return insets;
    final whole = Offset.zero & size;
    final avoided = DisplayFeatureSubScreen.avoidBounds(
      MediaQueryData(displayFeatures: displayFeatures),
    );
    if (avoided.isEmpty) return insets;
    final anchor =
        anchorPoint != null &&
            !avoided.any((bounds) => bounds.contains(anchorPoint))
        ? anchorPoint
        : whole.bottomLeft;
    Rect? part;
    var nearest = double.infinity;
    for (final screen in DisplayFeatureSubScreen.subScreensInBounds(
      whole,
      avoided,
    )) {
      final distance =
          (anchor -
                  Offset(
                    anchor.dx.clamp(screen.left, screen.right),
                    anchor.dy.clamp(screen.top, screen.bottom),
                  ))
              .distance;
      if (distance < nearest) {
        part = screen;
        nearest = distance;
      }
    }
    if (part == null) return insets;
    return EdgeInsets.fromLTRB(
      math.max(insets.left, part.left),
      math.max(insets.top, part.top),
      math.max(insets.right, whole.right - part.right),
      math.max(insets.bottom, whole.bottom - part.bottom),
    );
  }
}
