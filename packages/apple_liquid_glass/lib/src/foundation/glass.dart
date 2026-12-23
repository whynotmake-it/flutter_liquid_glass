import 'package:apple_liquid_glass/src/foundation/colors.dart';
import 'package:apple_liquid_glass/src/foundation/frame.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The glass a surface is made of: regular or clear, and an optional tint.
///
/// UIKit: `UIGlassEffect`. SwiftUI: `Glass`. A prominent button is glass
/// with a [tint].
///
/// See also:
///
///  * `GlassSurface`, a body of this glass.
///  * [GlassRole], the family a surface belongs to, which gives it its look.
///  * [GlassLens], what a lens body asks of its glass.
@immutable
final class Glass with Diagnosticable {
  /// The regular glass, the one bars, buttons and menus use, filled with
  /// [tint] when given.
  const Glass.regular({this.tint}) : isClear = false;

  /// The clear glass, for surfaces over rich media: it passes the backdrop
  /// through almost untouched, so its content needs contrast of its own.
  ///
  /// Filled with [tint] when given.
  const Glass.clear({this.tint}) : isClear = true;

  /// The color the glass is filled with, or null for untinted glass.
  final Color? tint;

  /// Whether this is the clear glass.
  final bool isClear;

  /// This glass filled with [tint] instead.
  Glass withTint(Color? tint) =>
      isClear ? Glass.clear(tint: tint) : Glass.regular(tint: tint);

  /// The glass between [a] and [b] at [t]: the tint lerps as a dynamic
  /// color, and regular and clear jump at the middle.
  static Glass? lerp(Glass? a, Glass? b, double t) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return (t < 0.5 ? a : b).withTint(
      GlassDynamicColor.lerp(a.tint, b.tint, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Glass && other.isClear == isClear && other.tint == tint;

  @override
  int get hashCode => Object.hash(isClear, tint);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'isClear',
          value: isClear,
          ifTrue: 'clear',
          ifFalse: 'regular',
        ),
      )
      ..add(ColorProperty('tint', tint, defaultValue: null));
  }
}

/// The UIKit glass family a surface belongs to.
///
/// Renderers read it to give each family its look (fill, shadow).
enum GlassRole() {
  /// A tab bar, toolbar or navigation bar platter.
  bar,

  /// A button or another free-standing control.
  control,

  /// A card that floats over the page: a menu, popover, alert or sheet.
  panel,

  /// A selection that slides over its control, or a switch's or slider's
  /// thumb that lifts into a clear lens under the finger.
  lens,

  /// A plain fill that draws no glass: a switch's or segmented control's
  /// track, a slider's track and fill, a disabled search field.
  track,
}

/// What a lens body ([GlassRole.lens]) is, which decides how its glass shows
/// what lies under it.
///
/// At rest ([GlassFrame.lift] 0) every kind draws as an opaque platter, white
/// unless its glass has a tint, and its glass comes in over the platter as it
/// lifts.
///
/// See also:
///
///  * [GlassLens], which carries it.
enum GlassLensKind() {
  /// The selection lens UIKit lifts out of a held tab bar or segmented
  /// control: lifted, it bends what lies under it, pulls in its surroundings
  /// and parts colors at its rim.
  selection,

  /// A held switch's thumb: its glass bends and frosts what lies under it
  /// strongly as it starts to lift and is clear once lifted, pulling in its
  /// surroundings as a selection does.
  switchThumb,

  /// A held slider's thumb: a small lens, as [switchThumb] is, that pulls
  /// nothing in.
  sliderThumb,

  /// The loupe a text field raises over its caret: glass of its own that
  /// bends what lies under it straight in at its rim, pulls nothing in and
  /// parts colors at its rim. Draw it at [GlassFrame.lift] 1: its frame's
  /// [GlassFrame.opacity] is how far it is open.
  loupe;

  /// Whether the lens is a small one, a switch's or slider's thumb, whose
  /// glass bends and frosts what lies under it strongly as it starts to lift
  /// and is clear once lifted.
  bool get small => this == switchThumb || this == sliderThumb;

  /// Whether the lifted lens pulls in what lies just outside it.
  bool get pulls => this == selection || this == switchThumb;
}

/// What a lens body ([GlassRole.lens]) asks of the glass it lifts into,
/// beyond its frames: how its glass shows what lies under it, as the
/// control that owns the lens measured it.
///
/// A lifted lens pulls in what lies just outside it, so the edges of the
/// track or bar under it show inside it with the page between them and the
/// rim, while its middle shows what lies under it in place. A renderer that
/// draws no such glass ignores it.
///
/// See also:
///
///  * [GlassRole.lens], the bodies it describes.
///  * [GlassLensContent], how a lens shows what its control draws over it.
///  * [GlassFrame.lift], how far a frame lifts the lens.
@immutable
final class GlassLens with Diagnosticable {
  /// The selection lens UIKit lifts out of a held tab bar or segmented control
  /// ([GlassLensKind.selection]).
  ///
  /// The default of a lens body.
  const GlassLens.selection({this.restingShadow})
    : kind = GlassLensKind.selection;

  /// A held switch's thumb ([GlassLensKind.switchThumb]).
  const GlassLens.switchThumb({this.restingShadow})
    : kind = GlassLensKind.switchThumb;

  /// A held slider's thumb ([GlassLensKind.sliderThumb]).
  const GlassLens.sliderThumb({this.restingShadow})
    : kind = GlassLensKind.sliderThumb;

  /// A text field's loupe ([GlassLensKind.loupe]), to draw lifted all the time
  /// it shows.
  const GlassLens.loupe() : kind = GlassLensKind.loupe, restingShadow = null;

  /// What the lens is.
  final GlassLensKind kind;

  /// The shadow the lens casts at rest, as its control measured it, or
  /// null for none.
  ///
  /// A renderer whose resting lens is a platter draws it outside the
  /// platter, and lets it darken and spread as the lens lifts until glass
  /// covers it. Its blur is [BoxShadow.blurSigma].
  final BoxShadow? restingShadow;

  @override
  bool operator ==(Object other) =>
      other is GlassLens &&
      other.kind == kind &&
      other.restingShadow == restingShadow;

  @override
  int get hashCode => Object.hash(kind, restingShadow);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassLensKind>('kind', kind))
      ..add(
        DiagnosticsProperty<BoxShadow>(
          'restingShadow',
          restingShadow,
          defaultValue: null,
        ),
      );
  }
}

/// How the renderer of a lens body ([GlassRole.lens]) shows what its
/// control draws over the lens: the selected look of the items under it.
///
/// UIKit draws what a lifted lens selects over the lens's glass and bends
/// it at the rim by a law of its own, apart from the bend of the glass. A
/// renderer whose lens does the same gives the control one of these
/// (`GlassSurfaceDetails.lensContent`), and the control paints its
/// selected content through it; without one the control paints the
/// content as it is.
///
/// See also:
///
///  * [GlassLens], what a lens asks of its glass.
///  * `GlassSurfaceDetails.lensContent`, where a renderer reports it.
abstract interface class GlassLensContent() {
  /// Paints what [content] paints as the lens of [frame], drawn in a box
  /// of [size] at [offset], shows it; a resting lens shows it as it is.
  ///
  /// The control calls this every time it paints its selected content,
  /// lifted or not. [content] paints in the coordinates of [offset],
  /// already clipped to the lens, and may run into another context than
  /// [context].
  void paint(
    PaintingContext context,
    Offset offset, {
    required GlassFrame frame,
    required Size size,
    required PaintingContextCallback content,
  });
}
