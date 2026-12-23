import 'dart:math';
import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:meta/meta.dart';

/// What Impeller does to a layer a clip cuts: it cuts the layer to the clip,
/// and starts fragment coordinates at the cut, only once the part it cuts off
/// either axis is 30 % or more of what is left (ComputeSaveLayerCoverage,
/// impeller/entity/save_layer_utils.cc; in_frame_copy_test fails when it
/// changes).
@internal
abstract final class ImpellerLayers {
  /// How far above and left of its pixels a read's layers are added, in
  /// device pixels.
  ///
  /// Impeller places a layer drawn inside another, such as the one a
  /// paragraph that fades at its edge is painted through, by the floor of its
  /// origin less the origin of the layer around it. Where the copy's edge
  /// cuts such a layer the two origins are the same number, less what 32-bit
  /// floats lose on the way: the copy's passes through the place of the glass
  /// on the screen, a fraction that moves with it. A hair above a whole pixel
  /// the floor is one pixel short, and the layer's content, all of the text,
  /// would stand one pixel of the copy aside, up to four of the screen's, for
  /// the frames the glass spent there (a lens sweeping over faded text on a
  /// Pixel 6a: 46 to 58 frames in 12 s, none without the fade). Drawn a
  /// little below whole pixels the floor always falls the same way. The
  /// read's own layers are placed by rounding, so nothing on the screen
  /// moves. Measured on the device only: no host test sees it.
  ///
  /// An image of a copy coarser than the screen is drawn as far above and
  /// left, with its passes: there text lies on the quarter of the copy's
  /// pixel it falls on (`CopyPlace.quartersText`), and text set on whole
  /// points falls on the edges of the quarters, a quarter aside in the frame
  /// for 1/32 of a pixel. Glass frosted by 2 points stepped over it by up to
  /// 23 levels on Metal as it went between an image and the frame
  /// (text_image_read_test).
  static const double nestedOriginBias = 1 / 32;

  /// The skew under which text drawn into a smaller copy lies where it is
  /// drawn: under a translation and a scale alone Impeller sets glyphs on
  /// whole pixels of their target (impeller/entity/contents/text_contents.cc).
  /// See `CopyPlace.deviceToCopy`; copy_text_motion_test fails when that
  /// changes.
  static const double glyphSkew = 1e-6;

  /// The most device pixels along each side one pixel of the target a
  /// copy's content is drawn into may stand for.
  ///
  /// Impeller draws into a target with four samples a pixel, so an edge it
  /// draws lands on a quarter of a pixel of the target: in a copy of 8
  /// device pixels a side, on every second device pixel. Under a frost of an
  /// eighth-size copy (macOS host, dpr 3), solid rows moving down a device
  /// pixel a frame moved what it showed every other frame, two at once, and
  /// moving sideways the frost's mean stepped 8 levels every other frame, as
  /// each rect covered a quarter of the copy's pixel more or less. A copy
  /// coarser than this is drawn at this many and halved to its own pixels
  /// (`ReadLayout.halvings`).
  static const int mostDrawnShare = 4;

  /// The rows and columns a layer keeps past the pixels pinned in it. Impeller
  /// sometimes sizes a layer drawn under a transform a hair off whole pixels,
  /// as a pressed sheet's, a row short; without the spare row the copy's
  /// levels lose their last row, the glass reads the copy unblurred there, and
  /// it flickers from frame to frame.
  static const int spare = 1;

  // Impeller draws a layer whole while a clip cuts off less than this part of
  // it along each axis, against the part left.
  static const double _mostCut = 0.3;

  /// Whether Impeller draws a layer of [layer] whole inside a clip of
  /// [clip], both in the same space.
  static bool keepsWhole(Rect layer, Rect clip) {
    final cut = layer.intersect(clip);
    if (cut.isEmpty) return false;
    return (layer.width - cut.width) / cut.width < _mostCut &&
        (layer.height - cut.height) / cut.height < _mostCut;
  }

  /// How far past its size a pinned layer's pin reaches, in its pixels.
  ///
  /// Impeller sizes a filtered layer by what its pin covers with the
  /// fraction cut off, and a pin of whole pixels drawn through a read's
  /// transform covers a hair less than them: glass under a clip at a
  /// fraction of a pixel lost its last row, 34 levels apart from its
  /// backdrop. Pinned half a pixel past, the layer keeps its own pixels.
  static const double pinPast = 0.5;

  /// Whether Impeller draws a pinned layer of [layer] whole inside a clip of
  /// [clip], both in the screen's device pixels.
  ///
  /// It weighs the layer's pin, [pinPast] past it, against the clip, which
  /// it rounds to whole pixels where the clip has hard edges and weighs as
  /// it lies where it anti-aliases (EntityPassClipStack::RecordClip); a
  /// layer is kept whole here only where it is either way. A copy's level
  /// rows a hard-edged clip at a fraction of a pixel cut by 29.6 % of the
  /// rest, 30.1 % so weighed, were cut off, and the glass read rows of
  /// nothing, 131 levels off its backdrop (read_source_fuzz_test).
  static bool keepsPinnedWhole(Rect layer, Rect clip) {
    final pinned =
        layer.topLeft & Size(layer.width + pinPast, layer.height + pinPast);
    final rounded = Rect.fromLTRB(
      clip.left.roundToDouble(),
      clip.top.roundToDouble(),
      clip.right.roundToDouble(),
      clip.bottom.roundToDouble(),
    );
    return keepsWhole(pinned, clip) && keepsWhole(pinned, rounded);
  }

  /// Whether Impeller draws a layer of [layer] whole inside [clip] (logical
  /// pixels). It measures the layer as drawn: the whole pixels it grows to
  /// can tip a layer just under the bound over it.
  static bool keepsWholeOn(DeviceBox layer, Rect clip, ViewPixels view) =>
      keepsWhole(layer.rect, clip.scaled(view.devicePixelRatio));

  /// The layer, at the screen's pixels, that holds [footprint] inside [clip]
  /// (logical pixels).
  ///
  /// The glass reads what lies past the clip, so the layer grows into the
  /// clip, empty, until the part cut off is less than Impeller's bound;
  /// where the clip leaves no room, it is cut to the clip. NEAR: there,
  /// glass reads the copy mirrored at the clip, up to 163 levels off over
  /// the 30 px of glass the host test leaves above such a clip.
  static DeviceBox layerIn(DeviceBox footprint, Rect clip, ViewPixels view) {
    if (keepsWholeOn(footprint, clip, view)) return footprint;
    (double, double)? grow(double lo, double hi, double from, double to) {
      final cut = max(from - lo, 0) + max(hi - to, 0);
      final inside = min(hi, to) - max(lo, from);
      if (inside <= 0) return null;
      // A margin below the bound keeps rounding off it.
      final wanted = cut / (_mostCut - 0.02);
      if (inside >= wanted) return (lo, hi);
      if (lo < from && hi > to) return null;
      if (lo < from) {
        final end = max(lo, from) + wanted;
        return end <= to ? (lo, end) : null;
      }
      final start = min(hi, to) - wanted;
      return start >= from ? (start, hi) : null;
    }

    final logical = view.logical(footprint);
    final x = grow(logical.left, logical.right, clip.left, clip.right);
    final y = grow(logical.top, logical.bottom, clip.top, clip.bottom);
    final inside = view.cover(logical.intersect(clip));
    if (x == null || y == null) return inside;
    final grown = view.cover(Rect.fromLTRB(x.$1, y.$1, x.$2, y.$2));
    return keepsWholeOn(grown, clip, view) ? grown : inside;
  }

  /// A device pixel at the top left and one at the bottom right of [layer]
  /// (logical pixels): a clip path that covers them too keeps its bounds at
  /// the layer's, so Impeller does not cut the layer.
  static (Rect, Rect) pinsOf(Rect layer, double devicePixelRatio) {
    final pixel = 1 / devicePixelRatio;
    return (
      layer.topLeft & Size.square(pixel),
      Rect.fromPoints(
        layer.bottomRight - Offset(pixel, pixel),
        layer.bottomRight,
      ),
    );
  }
}
