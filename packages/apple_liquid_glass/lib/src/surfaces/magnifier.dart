import 'dart:ui' show ImageFilter;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/surfaces/clip.dart';
import 'package:apple_liquid_glass/src/surfaces/renderer_scope.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassFrame;
export 'package:apple_liquid_glass/motion/animation.dart' show MotionSelection;

/// What a renderer needs to draw a magnifier: what lies under the body of
/// [frame] at the place [lens] maps there, clipped to the body and faded
/// with its [GlassFrame.drawnOpacity].
///
/// UIKit: the content of a text loupe.
///
/// See also:
///
///  * [GlassMagnifier], the widget that asks a renderer for it.
///  * `GlassRenderer.buildMagnifier`, where a renderer draws it.
@immutable
final class const GlassMagnifierDetails({
  /// The frames of the body the magnifier fills.
  required final MotionSelection<GlassFrame> frame,

  /// The magnification, in the coordinates of the view: a point of the
  /// screen goes where it shows in the magnifier.
  required final MotionSelection<Matrix4> lens,

  /// Where the box [frame]'s frames are laid out in lies in the view, which
  /// [lens] counts.
  final Offset origin = Offset.zero,
}) {
  /// Describes a magnifier over the body of [frame] that shows what [lens]
  /// maps there.
  this;

  /// The filter that magnifies and fades what lies under the body now.
  ///
  /// It fades before it magnifies, which comes to the same pixels: Impeller's
  /// color matrix reads what it is given at the nearest pixel
  /// (flutter/flutter#196725), which would step every edge the matrix
  /// enlarged.
  ImageFilter get filter => ImageFilter.compose(
    outer: ImageFilter.matrix(
      lens.value.storage,
      filterQuality: FilterQuality.high,
    ),
    inner: ColorFilter.matrix([
      ...[1, 0, 0, 0, 0],
      ...[0, 1, 0, 0, 0],
      ...[0, 0, 1, 0, 0],
      ...[0, 0, 0, frame.value.drawnOpacity, 0],
    ]),
  );

  /// How far past the body as drawn, in logical pixels, [filter] reads
  /// what lies under it now: the distance from the body to where [lens]
  /// takes its pixels from, both in the view, and the [_sampled] pixels
  /// around each of them it samples.
  double get reach {
    final frame = this.frame.value;
    if (frame.bodyRect == null) return 0;
    final body = GlassBody.of(frame, Size.zero).drawnRect.shift(origin);
    final inverse = Matrix4.tryInvert(lens.value);
    if (inverse == null) return body.longestSide;
    final source = MatrixUtils.transformRect(inverse, body);
    return [
          body.left - source.left,
          source.right - body.right,
          body.top - source.top,
          source.bottom - body.bottom,
          0.0,
        ].reduce((a, b) => a > b ? a : b) +
        _sampled;
  }

  /// How far past a point [filter]'s high quality sampling reads, in
  /// logical pixels: a cubic's two pixels on each side, at a device pixel a
  /// logical one or finer.
  static const _sampled = 2.0;

  /// Clips to the body of [frame], following it.
  CustomClipper<Path> get clipper => GlassFrameClipper(frame);
}

/// What lies under [frame]'s body magnified as [lens] maps it, drawn by the
/// renderer above (`GlassRenderer.buildMagnifier`).
///
/// See also:
///
///  * [GlassMagnifierDetails], what it hands the renderer.
///  * [FlatMagnifier], the flat renderer's.
///  * [RawMagnifier], Flutter's magnifier, which draws no glass.
class const GlassMagnifier({
  /// The frames of the body.
  required final MotionSelection<GlassFrame> frame,

  /// The magnification, in the coordinates of the view.
  required final MotionSelection<Matrix4> lens,

  /// Where the box [frame]'s frames are laid out in lies in the view, which
  /// [lens] counts.
  final Offset origin = Offset.zero,
  super.key,
}) extends StatelessWidget {
  /// A magnifier over the body of [frame].
  this;

  @override
  Widget build(BuildContext context) =>
      GlassRendererScope.of(
        context,
      ).buildMagnifier(
        context,
        GlassMagnifierDetails(frame: frame, lens: lens, origin: origin),
      );
}

/// The flat renderer's magnifier: a backdrop filter of its own, which
/// places the magnification in the view's coordinates while no layer of an
/// offset, such as a moved `RepaintBoundary`, lies between the view and it.
///
/// See also:
///
///  * [GlassMagnifier], which asks the renderer above.
///  * [GlassMagnifierDetails], what it draws.
class const FlatMagnifier({
  /// What to magnify.
  required final GlassMagnifierDetails details,
  super.key,
}) extends StatelessWidget {
  /// The magnifier [details] describes.
  this;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: details.clipper,
    child: MotionDriven(
      // Reads past the renderer: the flat renderer draws no glass, so its
      // loupe reads the backdrop itself, once while it shows.
      template: () => BackdropFilter(filter: details.filter),
      child: const SizedBox.expand(),
    ),
  );
}
