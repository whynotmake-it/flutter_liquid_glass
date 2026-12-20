import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Builds the loupe of a text field from [details]: it runs when the loupe
/// appears and when the field builds, never on a frame of its motion.
typedef GlassTextLoupeBuilder = Widget Function(
  BuildContext context,
  GlassTextLoupeDetails details,
);

/// What a [GlassTextLoupeBuilder] builds a text field's loupe from.
///
/// The builder is laid out over the whole overlay the loupe stands in, in
/// whose coordinates [frame]'s frames are, and lays the magnified line and
/// the loupe's glass over the whole of that box.
///
/// See also:
///
///  * `RawGlassTextField` and `RawGlassSearchField`, whose loupes it
///    describes.
///  * `TextLoupeMotion`, which moves the loupe.
///  * [RawMagnifier], Flutter's own magnifier.
final class const GlassTextLoupeDetails._({
  /// The frames of the loupe's body as `TextLoupeMotion` moves it: a lifted
  /// lens, for a body of `GlassRole.lens`, that fades in and out with
  /// [GlassFrame.opacity].
  required final MotionSelection<GlassFrame> frame,

  /// The magnification of the caret's line into the body, in the view's
  /// coordinates, for a `GlassMagnifier` laid under the loupe's glass: it
  /// magnifies what is drawn before it, so the glass goes after it.
  required final MotionSelection<Matrix4> lens,

  /// Where the overlay the loupe stands in lies in the view, which [lens]
  /// counts and [frame] does not.
  required final Offset origin,
}) {}

/// Package-internal members of [GlassTextLoupeDetails].
@internal
extension GlassTextLoupeDetailsInternal on GlassTextLoupeDetails {
  /// Describes a loupe whose body moves by [frame] and magnifies its line
  /// by [lens], in an overlay at [origin] in the view.
  static GlassTextLoupeDetails create({
    required MotionSelection<GlassFrame> frame,
    required MotionSelection<Matrix4> lens,
    required Offset origin,
  }) => GlassTextLoupeDetails._(frame: frame, lens: lens, origin: origin);
}

/// Stands for a text field's loupe where Flutter places its magnifier,
/// which Flutter takes out at once when the gesture ends: its leaving
/// closes the loupe, which shrinks back into the caret on its own.
@internal
class const LoupeRelay(
  /// Closes the loupe.
  final VoidCallback onGone, {
  super.key,
}) extends StatefulWidget {
  /// Creates a stand-in that calls [onGone] as it leaves the tree.
  this;

  @override
  State<LoupeRelay> createState() => _LoupeRelayState();
}

class _LoupeRelayState() extends State<LoupeRelay> {
  @override
  void dispose() {
    widget.onGone();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
