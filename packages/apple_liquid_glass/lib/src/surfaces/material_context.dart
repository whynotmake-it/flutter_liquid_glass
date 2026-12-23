import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/surfaces/backdrop_fill.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass/src/surfaces/solid_backdrop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// What the content at a context sits on: glass, or an opaque fill.
///
/// UIKit: none; content in a `UIVisualEffectView`'s `contentView` draws
/// through the effect's vibrancy. SwiftUI:
/// `EnvironmentValues.backgroundMaterial`. Flutter: none.
///
/// A [GlassMaterialScope] says it for its subtree and [of] reads the
/// nearest. A sheet says it for its content: glass while it floats, its
/// opaque fill once it docks, and the share between as the fill fades in
/// over the glass. A box of an opaque colour of its own, such as a list
/// card of the app's colour, says so for what it holds with
/// [GlassMaterialScope.opaque]. Content that reads it follows it: a
/// [GlassVibrantFill] shows the glass where the content sits on glass and
/// its colour where it does not.
///
/// Fidelity. Only the sheet says its content sits on glass: vibrancy over
/// other materials, such as a menu's or a popover's glass, is not
/// measured, so content anywhere else counts as on an opaque fill.
///
/// See also:
///
///  * [GlassMaterialScope], which says it for a subtree.
///  * [GlassVibrantFill], a fill that follows it.
@immutable
final class const GlassMaterialContext._(
  /// How much of what the content sits on is glass: 1 on glass, 0 on an opaque
  /// fill, and between while a fill fades in over glass.
  ///
  /// It moves every frame of a sheet's docking with no build: read it where a
  /// motion value is read, as a `MotionTransition` does.
  final ValueListenable<double> glass,

  /// Whether the content counts as on glass: more than half of what it sits on
  /// is.
  ///
  /// What cannot fade with [glass] switches here, as a list row's press does.
  final bool isGlass,
  final ValueListenable<double> _opaqueShare,
) {
  /// Content on an opaque fill, as content is where no scope says
  /// otherwise.
  static const GlassMaterialContext opaque = GlassMaterialContext._(
    AlwaysStoppedAnimation<double>(0),
    false,
    AlwaysStoppedAnimation<double>(1),
  );

  bool get _alwaysOpaque => identical(glass, opaque.glass);

  /// The material around [context], [opaque] outside any
  /// [GlassMaterialScope]; [context] rebuilds when [isGlass] changes.
  static GlassMaterialContext of(BuildContext context) =>
      maybeOf(context) ?? opaque;

  /// The material around [context], or null outside any
  /// [GlassMaterialScope]; [context] rebuilds when [isGlass] changes.
  static GlassMaterialContext? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MaterialScope>()?.material;

  @override
  bool operator ==(Object other) =>
      other is GlassMaterialContext &&
      identical(other.glass, glass) &&
      other.isGlass == isGlass;

  @override
  int get hashCode => Object.hash(identityHashCode(glass), isGlass);

  @override
  String toString() => _alwaysOpaque
      ? 'GlassMaterialContext.opaque'
      : 'GlassMaterialContext(isGlass: $isGlass, glass: ${glass.value})';
}

/// Says what the content below sits on, for [GlassMaterialContext.of].
///
/// A presentation that draws glass behind its content, and an opaque fill
/// over the glass at times, puts one around its content, as the sheet
/// does. Content below rebuilds only when it stops or starts counting as
/// on glass ([GlassMaterialContext.isGlass]).
///
/// See also:
///
///  * [GlassMaterialContext], what content below reads.
///  * [GlassVibrantFill], a fill that follows it.
class GlassMaterialScope extends StatefulWidget {
  /// Content on what is [glass] glass, from 0 on an opaque fill to 1 on
  /// glass.
  ///
  /// It leaves what glass below reads as the scope around says.
  const GlassMaterialScope({
    required this.glass,
    required this.child,
    super.key,
  }) : color = null,
       _backdrop = false;

  /// Content on an opaque fill: what a box of its own opaque [color] holds,
  /// such as a card of the app's colour.
  ///
  /// Glass below reads nothing of the screen: it is drawn over [color], with
  /// no copy, no pass and no blur. Without a [color], or with a translucent
  /// one, glass below reads the screen, as over a picture or over a fill
  /// that changes under the glass, such as a pressed row's highlight.
  ///
  /// NEAR: what is painted between the color and the glass does not show
  /// through the glass, such as a separator its rim would bend, and a button
  /// on a plain card is 0.02 levels of 255 off the read on average and 16 at
  /// most, at its rim, at 3 device pixels per point. Thumbs and other lifted
  /// lenses keep reading, because what they magnify is the point.
  const GlassMaterialScope.opaque({required this.child, this.color, super.key})
    : glass = const AlwaysStoppedAnimation<double>(0),
      _backdrop = true;

  /// How much of what the content sits on is glass
  /// ([GlassMaterialContext.glass]).
  final ValueListenable<double> glass;

  /// The opaque color glass below is drawn over, given to
  /// [GlassMaterialScope.opaque]; null there where glass below reads the
  /// screen, and always null in a scope made with [GlassMaterialScope.new].
  final Color? color;

  final bool _backdrop;

  /// The content.
  final Widget child;

  @override
  State<GlassMaterialScope> createState() => _GlassMaterialScopeState();
}

class _GlassMaterialScopeState() extends State<GlassMaterialScope> {
  late GlassMaterialContext _material = _materialOf(widget.glass);

  static GlassMaterialContext _materialOf(ValueListenable<double> glass) =>
      identical(glass, GlassMaterialContext.opaque.glass)
      ? GlassMaterialContext.opaque
      : GlassMaterialContext._(
          glass,
          _countsAsGlass(glass),
          _OpaqueShare(glass),
        );

  static bool _countsAsGlass(ValueListenable<double> glass) =>
      glass.value > 0.5;

  bool _waits = false;

  void _changed() {
    final isGlass = _countsAsGlass(widget.glass);
    if (isGlass == _material.isGlass) return;
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      if (_waits) return;
      _waits = true;
      // After the frame: a share set as the frame lays out, as a sheet's
      // first layout sets it, comes after the frame's build. What follows
      // the share draws it in this frame; what switches at the half, a
      // scroll band or a press, shows nothing at a sheet's first layout.
      scheduler.addPostFrameCallback((_) {
        _waits = false;
        if (mounted) _changed();
      });
      return;
    }
    setState(() {
      _material = GlassMaterialContext._(
        _material.glass,
        isGlass,
        _material._opaqueShare,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    widget.glass.addListener(_changed);
  }

  @override
  void didUpdateWidget(GlassMaterialScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.glass, widget.glass)) return;
    oldWidget.glass.removeListener(_changed);
    widget.glass.addListener(_changed);
    _material = _materialOf(widget.glass);
  }

  @override
  void dispose() {
    widget.glass.removeListener(_changed);
    super.dispose();
  }

  // Kept while its color and child stay, so that the scope rebuilding as
  // its share crosses the half does not rebuild it too.
  GlassSolidBackdrop? _backdrop;

  @override
  Widget build(BuildContext context) {
    final color = widget._backdrop
        ? GlassDynamicColor.maybeResolve(widget.color, context)
        : GlassSolidBackdrop.colorOf(context);
    final kept = _backdrop;
    final backdrop = _backdrop =
        kept != null &&
            kept.color == color &&
            identical(kept.child, widget.child)
        ? kept
        : GlassSolidBackdrop(color: color, child: widget.child);
    return _MaterialScope(material: _material, child: backdrop);
  }
}

class const _MaterialScope({
  required final GlassMaterialContext material,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_MaterialScope oldWidget) =>
      oldWidget.material != material;
}

final class _OpaqueShare(final ValueListenable<double> _glass)
    implements ValueListenable<double> {
  @override
  double get value => 1 - _glass.value;

  @override
  void addListener(VoidCallback listener) => _glass.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _glass.removeListener(listener);
}

// Whether a colour shown at an opaque share leaves what lies under it in
// sight, heard through the share itself: what hides behind it acts only
// when the answer flips.
final class const _Uncovered(final ValueListenable<double> _share)
    implements ValueListenable<bool> {
  @override
  bool get value => _share.value < 1;

  @override
  void addListener(VoidCallback listener) => _share.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _share.removeListener(listener);
}

/// How a [GlassVibrantFill] shifts the glass under it: every colour
/// channel moved by [light] levels of 255 in the light appearance and by
/// [dark] in the dark one, negative toward black.
///
/// See also:
///
///  * [GlassVibrantFill], the fill that shifts the glass by it.
///  * [ColorFilter.matrix], the form it takes.
@immutable
final class const GlassVibrancy({
  /// The shift of each channel in the light appearance, of 255.
  required final double light,

  /// The shift of each channel in the dark appearance, of 255.
  required final double dark,
}) {
  /// A shift of [light] levels in light and [dark] in dark.
  this;

  /// The shift in [brightness] as [ColorFilter.matrix] takes it.
  List<double> matrixOf(Brightness brightness) {
    final bias = brightness == Brightness.dark ? dark : light;
    return [
      1, 0, 0, 0, bias, //
      0, 1, 0, 0, bias, //
      0, 0, 1, 0, bias, //
      0, 0, 0, 1, 0, //
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is GlassVibrancy && other.light == light && other.dark == dark;

  @override
  int get hashCode => Object.hash(light, dark);

  @override
  String toString() => 'GlassVibrancy($light, $dark)';
}

/// A box filled as iOS 27 fills a cell on a sheet's glass: the glass under
/// it shifted by [vibrancy] where the content sits on glass, [color] where
/// it sits on an opaque fill ([GlassMaterialContext]).
///
/// UIKit: a cell's background drawn through a vibrant colour matrix over
/// the glass of a sheet. SwiftUI: none. Flutter: none.
///
/// Without a [strength] the fill follows the material as the sheet's own
/// fill does: [color] fades in over the shifted glass by the share of
/// the material that is not glass; once an opaque [color] covers it whole,
/// as on a docked sheet, the shifted glass is left out and reads nothing.
/// Without a [vibrancy] the glass shows as it is, as a grouped list's page
/// does in a floating sheet.
///
/// With a [strength], for a highlight that shows for a moment, the fill
/// shows at that share, and switches where the content stops counting as
/// on glass ([GlassMaterialContext.isGlass]): on glass the shifted glass
/// at that strength, which reads nothing at 0; otherwise [color] at that
/// opacity.
///
/// Outside a [GlassMaterialScope], or in [GlassMaterialScope.opaque], it is
/// [color]. A renderer that reads no backdrop fills the shifted glass with
/// [color] ([GlassBackdropFill]).
///
/// See also:
///
///  * [GlassVibrancy], how it shifts the glass.
///  * [GlassMaterialScope], which says what it sits on.
///  * [GlassBackdropFill], the fill it asks the renderer for.
class const GlassVibrantFill({
  /// The colour of the fill on an opaque fill.
  ///
  /// Resolve a `GlassDynamicColor` first (`GlassDynamicColor.resolve`): the
  /// fill reads its channels.
  required final Color color,

  /// How the fill shifts the glass under it, or null to leave it as it is.
  final GlassVibrancy? vibrancy,

  /// How much of the fill shows, 0 to 1, or null for all of it.
  ///
  /// Read it in a motion template: a motion value keeps the fill following with
  /// no build.
  final ValueListenable<double>? strength,

  /// The content, laid out as the fill.
  final Widget? child,
  super.key,
}) extends StatelessWidget {
  /// A fill of [color] that shows the glass under it on glass.
  this;

  @override
  Widget build(BuildContext context) {
    final material = GlassMaterialContext.maybeOf(context);
    final traits = GlassTraits.of(context);
    final strength = this.strength;
    final vibrancy = this.vibrancy;
    final child = this.child;
    // A page's fill leaves the glass under it as it is where it sits on some;
    // a cell's shifts it, and cells come by the dozen.
    final whole = vibrancy == null
        ? GlassGround(color: color, child: child)
        : ColoredBox(color: color, child: child);
    if (traits.reduceTransparency) {
      if (strength == null) return whole;
      return Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: MotionTransition(
              opacity: strength,
              child: ColoredBox(color: color),
            ),
          ),
          ?child,
        ],
      );
    }
    if (strength == null && (material == null || material._alwaysOpaque)) {
      return whole;
    }
    final on = material ?? GlassMaterialContext.opaque;
    final glass = !on._alwaysOpaque && (strength == null || on.isGlass);
    final shifted = glass && vibrancy != null
        ? GlassBackdropFill(
            matrix: vibrancy.matrixOf(traits.brightness),
            fallback: color,
            strength: strength,
          )
        : null;
    final layers = [
      // An opaque colour at a whole share hides the shifted glass: left
      // unpainted until the share drops, it reads nothing.
      if (shifted != null && strength == null && color.a == 1)
        MotionVisibility(visible: _Uncovered(on._opaqueShare), child: shifted)
      else
        ?shifted,
      if (strength == null || !on.isGlass)
        MotionTransition(
          opacity: strength ?? on._opaqueShare,
          child: ColoredBox(color: color),
        ),
    ];
    if (layers.isEmpty) return child ?? const SizedBox.shrink();
    if (child == null && layers.length == 1) return layers.single;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        for (final layer in layers) Positioned.fill(child: layer),
        ?child,
      ],
    );
  }
}
