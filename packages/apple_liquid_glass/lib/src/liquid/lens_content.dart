import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/widgets.dart';

export 'package:liquid_glass_renderer/painting.dart'
    show LiquidGlassContentBend;

/// How a lifted lens shows what it selects, as iOS 27 does.
///
/// As on the lifted tab bar and segmented control lenses of iOS 27.2: iOS draws
/// the selected look of the items over the lens's glass and moves it away from
/// the rim twice, each time along a quarter circle that is strongest at the
/// rim: first by the bend the lens gives its content, [contentBendAmount] of
/// its short side over [contentBendDepth] of it ([contentBend]), then by the
/// bend the lift adds, [liftBend] over [liftBendDepth] on every lens. So the
/// rim of a tab bar's lens shows what lies 14 points inside it, 4.2 points
/// deep shows what lies 8.4 points deep, the nearest to the rim that ever
/// shows, and from 11.2 points deep everything shows in place. Both bends grow
/// with the lift. Under Reduce Transparency UIKit takes the lift's bend away
/// and keeps the content's own (iOS 27.2 simulator).
///
/// What the bends show is parted with the glass under it: the lens parts
/// the colors of everything inside its rim by the renderer's one law for
/// its glass (`LiquidGlassSettings.ios27Lens`), so a label that reaches the
/// rim spreads into its colors there the way the page behind the glass
/// does.
///
/// A renderer of an app's own reads it to bend what a lifted lens selects as
/// the package's renderers do; [LiquidLensContent] draws it with liquid
/// glass.
///
/// See also:
///
///  * [LiquidLensContent], which draws the bends over a lifted lens.
///  * [LiquidGlassContentBend.shownDepthThrough], what [bends] show at a
///    depth.
///  * `GlassLensShadowLaw`, the shadows of a lifted lens.
abstract final class GlassLensContentLaw() {
  /// How far a lens moves what it selects away from the rim, at the rim, as
  /// a share of its short side: 14 points on a tab bar's lens 70 points
  /// high.
  static const double contentBendAmount = 0.2;

  /// How deep from the rim [contentBendAmount] reaches, as a share of the
  /// lens's short side: 11.2 points on a tab bar's lens.
  static const double contentBendDepth = 0.16;

  /// How far the lift moves the content away from the rim, at the rim.
  static const double liftBend = 17.5;

  /// How deep from the rim [liftBend] reaches.
  static const double liftBendDepth = 11.2;

  /// How a lens of short side [shortSide], lifted by [lift], bends
  /// what it selects. A small lens bends none.
  static LiquidGlassContentBend contentBend(
    double shortSide, {
    required bool small,
    double lift = 1,
  }) => small
      ? const LiquidGlassContentBend(amount: 0, depth: 0)
      : LiquidGlassContentBend(
          amount: contentBendAmount * shortSide * lift,
          depth: contentBendDepth * shortSide,
        );

  /// The bends of a lens of short side [shortSide] lifted by
  /// [lift], from the one nearest the eye, under Reduce Transparency where
  /// [reduceTransparency] says so.
  static List<LiquidGlassContentBend> bends(
    double shortSide, {
    double lift = 1,
    bool reduceTransparency = false,
  }) {
    return [
      contentBend(shortSide, small: false, lift: lift),
      if (!reduceTransparency)
        LiquidGlassContentBend(amount: liftBend * lift, depth: liftBendDepth),
    ];
  }
}

/// Bends what a control selects over the lifted lens [details] describes
/// ([GlassLensContentLaw]) wherever liquid glass draws, and builds [child]
/// as it is.
///
/// `LiquidGlassRenderer` builds one around every lens; a renderer of an
/// app's own builds it around a lens's body, so that its lenses show what
/// they select as the package's do:
///
/// ```dart
/// class LensRenderer extends GlassRenderer {
///   const LensRenderer();
///
///   @override
///   Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
///     final body = FlatGlassSurface(details: details);
///     return buildHighlights(
///       context,
///       details,
///       details.role != GlassRole.lens
///           ? body
///           : LiquidLensContent(
///               details: details,
///               child: Stack(
///                 fit: StackFit.passthrough,
///                 children: [
///                   body,
///                   Positioned.fill(
///                     child: GlassLensShadows(details: details),
///                   ),
///                 ],
///               ),
///             ),
///     );
///   }
/// }
/// ```
///
/// It reports how the lens shows its content through
/// `GlassSurfaceDetails.lensContent` while the lens is not small and the
/// theme's `LiquidGlassFallback` draws full glass on this device
/// (`liquidGlassSupport`), and null otherwise, so that the control paints
/// what it selects as it is there. It draws at the view's pixel ratio and
/// follows Reduce Transparency ([GlassTraits]), moves its report when the
/// details bring another notifier, and withdraws it when it leaves, unless
/// another lens has written over it.
///
/// The content is drawn through the renderer's [LiquidGlassBentContent]:
/// one offscreen pass the size of the lens while it is lifted, none at
/// rest, where the content is painted as it is.
///
/// Fidelity. The bend and the parting are iOS 27's laws, NEAR: both follow an
/// outline with circular corners, and the content is parted in a picture of its
/// own, every color covering the glass by what its own reads hold, where iOS
/// parts the content and the glass as one picture. The two agree wherever the
/// lens draws onto an opaque page; inside a layer that holds nothing under the
/// lens the content covers by its widest color. NEAR: UIKit lays the rim's
/// light and the inner shadow over the content; here the content lies over
/// them, which shows only where content reaches the rim.
///
/// See also:
///
///  * [GlassLensContentLaw], the bends it draws.
///  * `GlassLensShadows`, the shadows of the same lens.
///  * [GlassLensContent], the seam a control paints its content through.
class const LiquidLensContent({
  /// The lens body whose content it bends.
  required final GlassSurfaceDetails details,

  /// What the renderer builds for the lens.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Bends the content of the lens [details] describes.
  this;

  @override
  State<LiquidLensContent> createState() => _LiquidLensContentState();
}

class _LiquidLensContentState() extends State<LiquidLensContent> {
  final _content = BentLensContent();
  ValueNotifier<GlassLensContent?>? _report;

  @override
  void initState() {
    super.initState();
    liquidGlassSupport.addListener(_supportChanged);
  }

  void _supportChanged() => setState(() {});

  void _withdraw() {
    final report = _report;
    if (report != null && identical(report.value, _content)) {
      report.value = null;
    }
  }

  @override
  void dispose() {
    liquidGlassSupport.removeListener(_supportChanged);
    _withdraw();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    if (!identical(_report, details.lensContent)) {
      _withdraw();
      _report = details.lensContent;
    }
    final traits = GlassTraits.of(context);
    _content
      .._devicePixelRatio = traits.viewPixelRatio
      .._reduceTransparency = traits.reduceTransparency;
    final fullGlass = LiquidGlassTheme.of(
      context,
    ).effectiveFallback.drawsFullGlass(liquidGlassSupport.value);
    _report?.value = fullGlass && details.lens.kind == GlassLensKind.selection
        ? _content
        : null;
    return widget.child;
  }
}

/// How a lifted lens shows the content a control draws over it, by
/// [GlassLensContentLaw]; [LiquidLensContent] reports it and keeps it
/// following the traits.
@internal
final class BentLensContent() implements GlassLensContent {
  /// Creates the content of one lens; it keeps a picture while the lens is
  /// lifted.
  this;

  double _devicePixelRatio = 1;
  bool _reduceTransparency = false;
  final _bent = LiquidGlassBentContent();

  /// Releases the last picture.
  void dispose() => _bent.dispose();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required GlassFrame frame,
    required Size size,
    required PaintingContextCallback content,
  }) {
    final placed = GlassBody.of(frame, size);
    final body = placed.drawnRect;
    if (frame.lift <= GlassFrame.restingLift ||
        frame.outline != null ||
        body.isEmpty) {
      // A resting lens keeps no picture.
      _bent.dispose();
      return content(context, offset);
    }
    final lift = frame.drawnLift;
    final drawn = body.shift(offset);
    _bent.paint(
      context,
      offset,
      rect: drawn,
      radius: placed.drawnRadius,
      clip: placed.edgeInBox.shift(offset),
      bends: GlassLensContentLaw.bends(
        body.shortestSide,
        lift: lift,
        reduceTransparency: _reduceTransparency,
      ),
      parting: liquidGlassLensOf(
        LiquidGlassSettings.ios27Lens(lift: lift),
        shortSide: drawn.shortestSide,
      ),
      devicePixelRatio: _devicePixelRatio,
      content: content,
    );
  }
}
