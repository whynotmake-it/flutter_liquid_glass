part of 'sheet.dart';

/// Builds a glass sheet's background from [details]; it runs when the
/// sheet's placement or look changes, not as the sheet moves.
typedef GlassSheetBackgroundBuilder = Widget Function(
  BuildContext context,
  GlassSheetBackgroundDetails details,
);

/// Builds what a glass sheet's drag handle band draws from [details]; it runs
/// when the detent, the detents or the drag handle change, not as the sheet
/// moves.
typedef GlassSheetDragHandleBuilder = Widget Function(
  BuildContext context,
  GlassSheetDragHandleDetails details,
);

/// What a [GlassSheetBackgroundBuilder] builds a sheet's background from:
/// the sheet's ([RawGlassSheetBackgroundDetails]) and its look.
///
/// What the builder returns fills the sheet's body, under its content and
/// inside its clip, and moves with it. The sheet does not build it again as
/// it moves: what moves arrives as a listenable.
///
/// See also:
///
///  * [GlassSheetStyle.backgroundBuilder], which gets them.
///  * [GlassSheetBackground], the default background, a part a builder may
///    keep.
@immutable
final class const GlassSheetBackgroundDetails({
  required super.frame,
  required super.fill,
  required super.stance,

  /// The look the sheet draws with: its own style over the theme's and the
  /// defaults, the background and drag handle colors set.
  ///
  /// [GlassSheetBackground] draws with it unless it is given a style of its
  /// own.
  required final GlassSheetStyle style,
}) extends RawGlassSheetBackgroundDetails {
  /// Describes a sheet's background.
  this;
}

/// What a [GlassSheetDragHandleBuilder] builds the inside of a sheet's drag
/// handle band from: the sheet's ([RawGlassSheetDragHandleDetails]) and its
/// look.
///
/// The sheet keeps the band around what the builder returns: its 44 point
/// target, its semantics and the steps through the detents.
///
/// See also:
///
///  * [GlassSheetStyle.dragHandleBuilder], which gets them.
///  * [GlassSheetDragHandle], the default drag handle, a part a builder may
///    keep.
@immutable
final class const GlassSheetDragHandleDetails({
  required super.shown,
  required super.detent,
  required super.detents,

  /// The look the sheet draws with: its own style over the theme's and the
  /// defaults, the background and drag handle colors set.
  ///
  /// [GlassSheetDragHandle] draws with it unless it is given a style of its
  /// own.
  required final GlassSheetStyle style,
}) extends RawGlassSheetDragHandleDetails {
  /// Describes a sheet's drag handle.
  this;
}

/// A glass sheet's background, the default one and a part a
/// [GlassSheetStyle.backgroundBuilder] may keep: liquid glass in the outline
/// of [GlassSheetBackgroundDetails.frame] while the sheet floats, and the
/// background color as it docks, faded in by
/// [GlassSheetBackgroundDetails.fill].
///
/// Where the fill is whole the glass is not drawn and reads nothing; where it
/// is none the color is not drawn.
///
/// It fills the sheet's body.
///
/// See also:
///
///  * [GlassSheetBackgroundDetails], what it draws.
///  * [GlassSheetStyle.backgroundColor], its fill.
class const GlassSheetBackground({
  /// The background it draws.
  required final GlassSheetBackgroundDetails details,

  /// The look in place of the sheet's, over the theme's sheet style and the
  /// defaults; null draws the sheet's ([GlassSheetBackgroundDetails.style]).
  final GlassSheetStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates the default background for [details].
  this;

  @override
  Widget build(BuildContext context) {
    final color = GlassSheetStyleInternal.resolve(
      context,
      style ?? details.style,
    ).backgroundColor!;
    final fill = details.fill;
    final frame = details.frame;
    return Stack(
      fit: StackFit.expand,
      children: [
        MotionVisibility(
          visible: _FillGate(fill, _FillGate.glass),
          child: frame is MotionSelection<GlassFrame>
              ? GlassSurface.live(
                  frame: frame,
                  role: GlassRole.panel,
                  child: const SizedBox.expand(),
                )
              : GlassSurface.written(
                  frame: frame,
                  role: GlassRole.panel,
                  child: const SizedBox.expand(),
                ),
        ),
        MotionVisibility(
          visible: _FillGate(fill, _FillGate.opaque),
          child: GlassGround(color: color),
        ),
        MotionVisibility(
          visible: _FillGate(fill, _FillGate.fading),
          child: MotionTransition(
            opacity: fill,
            child: ColoredBox(color: color),
          ),
        ),
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<GlassSheetStyle>('style', style, defaultValue: null),
    );
  }
}

/// A glass sheet's drag handle, the default one and a part a
/// [GlassSheetStyle.dragHandleBuilder] may keep: a 60 by 4 point stadium in the
/// drag handle color, or nothing where the sheet has no drag handle
/// ([GlassSheetDragHandleDetails.shown]).
///
/// Measured: 60 by 4 points, its top 6 below the sheet's (sheets passport,
/// "Spec - laws").
///
/// See also:
///
///  * [GlassSheetDragHandleDetails], what it draws.
///  * [GlassSheetStyle.dragHandleColor], its color.
class const GlassSheetDragHandle({
  /// The drag handle it draws.
  required final GlassSheetDragHandleDetails details,

  /// The look in place of the sheet's, over the theme's sheet style and the
  /// defaults; null draws the sheet's ([GlassSheetDragHandleDetails.style]).
  final GlassSheetStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates the default drag handle for [details].
  this;

  @override
  Widget build(BuildContext context) {
    if (!details.shown) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: GlassSheetStyleInternal.resolve(
          context,
          style ?? details.style,
        ).dragHandleColor,
        shape: const StadiumBorder(),
      ),
      child: SizedBox.fromSize(size: glassSheetDragHandleSize),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<GlassSheetStyle>('style', style, defaultValue: null),
    );
  }
}

// Whether a sheet's fill is in one of three ranges, heard through the fill
// itself: what shows it acts only when the answer flips.
final class const _FillGate(
  final ValueListenable<double> _fill,
  final bool Function(double fill) _test,
) implements ValueListenable<bool> {
  static bool glass(double fill) => fill < 1;

  static bool opaque(double fill) => fill >= 1;

  static bool fading(double fill) => fill > 0 && fill < 1;

  @override
  bool get value => _test(_fill.value);

  @override
  void addListener(VoidCallback listener) => _fill.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _fill.removeListener(listener);
}
