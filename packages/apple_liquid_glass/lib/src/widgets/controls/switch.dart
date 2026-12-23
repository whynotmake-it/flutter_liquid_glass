import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassSwitchMetrics;
export 'package:apple_liquid_glass/raw.dart' show GlassSwitchDetails;

part 'package:apple_liquid_glass/src/widgets/controls/switch.style.g.dart';

/// The look of a [GlassSwitch], like Flutter's `ButtonStyle`.
///
/// A [WidgetStateProperty] field is resolved against the switch's states, and
/// every other field holds one value for all of them. A switch looks a field
/// up in its own style, then in the theme's, then in its defaults, state by
/// state: a property that gives null for a state leaves that state to the
/// next one. [merge] combines two styles the same way.
///
/// See also:
///
///  * [GlassSwitch], the switch it styles.
///  * [GlassSwitchMetrics], its geometry.
@immutable
class const GlassSwitchStyle({
  /// The fill of the resting thumb (UIKit `thumbTintColor`).
  final WidgetStateProperty<Color?>? thumbColor,

  /// The track when on (UIKit `onTintColor`).
  final WidgetStateProperty<Color?>? activeTrackColor,

  /// The track when off; by default 0x3C3C43 in light and 0xEBEBF5 in dark at
  /// 30 percent ([GlassColors.tertiaryLabel]'s colors), and under Increase
  /// Contrast at 70 and 55 percent.
  ///
  /// Measured on the iOS 27.2 simulator and an iPhone 16 Pro (switch passport,
  /// "Recheck").
  final WidgetStateProperty<Color?>? inactiveTrackColor,

  /// The ring around a switch focused from the keyboard; null derives it
  /// from systemBlue as Flutter's Cupertino controls do, and a transparent
  /// color draws none.
  final Color? focusColor,

  /// What a mouse over the switch adds to its track; null for a pressed
  /// glass's wash at half strength, and a transparent color shows none.
  final Color? hoverColor,

  /// The switch's geometry: its track and its thumb at rest and lifted; null
  /// leaves it to the theme, then iOS's ([GlassSwitchMetrics.ios]).
  ///
  /// The thumb's travel and the drag's distances follow it, and a [builder]
  /// lays out by it too.
  ///
  /// Fidelity. Only iOS's metrics are measured; others carry the measured
  /// motion scaled to their box.
  final GlassSwitchMetrics? metrics,

  /// Builds the switch's look in place of the default one; the switch then
  /// ignores the colors, and [metrics] still sizes it.
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassSwitchBuilder? builder,
}) extends GlassStyle<GlassSwitchStyle> with _$GlassSwitchStyle {
  /// Creates a style.
  this;
}

/// UIKit's lifted thumb: on the iPhone 16 Pro references it shows the
/// track's edges 0.755 of its height apart.
const _thumbLens = GlassLens.switchThumb();

/// An iOS 27 on/off switch whose thumb turns into glass under the finger.
///
/// UIKit: `UISwitch`. SwiftUI: `Toggle` with the switch style. Flutter:
/// `CupertinoSwitch`.
///
/// The app holds the state: pass it as [value] and set it again in
/// [onChanged]; a switch whose [value] does not follow returns to it. A
/// null [onChanged] disables the switch. [style], usually built with
/// [styleFrom], changes the thumb and track colors, and its metrics the
/// switch's size. A switch often stands as the `trailing` control of a
/// `GlassListRow`.
///
/// ```dart
/// GlassSwitch(
///   value: wifi,
///   onChanged: (on) => setState(() => wifi = on),
/// )
/// ```
///
/// The track is a plain fill on every renderer, and the thumb an opaque
/// platter at rest. While a finger lifts the thumb, the liquid renderer
/// turns it into liquid glass and the fake renderer into blurred glass;
/// the flat renderer, which also draws when no `GlassScope` is above,
/// fades the platter and gives it a rim.
///
/// Its touch, keys, haptics and motion are [RawGlassSwitch]'s. Under On/Off
/// Labels its track carries [GlassSwitchLabels]' marks. A disabled
/// switch draws at half opacity. Focused from the keyboard its track draws
/// the renderer's focus ring, and under a mouse it takes the renderer's
/// hover response.
///
/// Fidelity. Measured on an iPhone 16 Pro: the disabled opacity, in light and
/// dark, on and off (switch passport, "Disabled"). NEAR: the lifted thumb shows
/// the track's edges 0.77 of its height apart on the liquid renderer, where the
/// iPhone shows 0.755 (glass optics passport, "Lifted lens optics"). The focus
/// ring and the hover response are approximations of the platform, not
/// measured.
///
/// See also:
///
///  * [RawGlassSwitch], the core it is built on.
///  * [GlassSwitchStyle], its look.
///  * `GlassListRow`, whose trailing control it often is.
///  * `CupertinoSwitch`, Flutter's iOS switch.
class const GlassSwitch({
  /// Whether the switch is on.
  required final bool value,

  /// Called with the new value when the user toggles the switch; null
  /// disables it.
  required final ValueChanged<bool>? onChanged,

  /// The look, over the theme's and the switch's defaults.
  final GlassSwitchStyle? style,

  /// Where the switch writes its states, or null for its own.
  final WidgetStatesController? statesController,

  /// The switch's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the switch takes focus when it first appears.
  final bool autofocus = false,

  /// What accessibility reads for the switch.
  final String? semanticLabel,
  super.key,
}) extends StatelessWidget {
  /// Creates a switch showing [value].
  this;

  /// A style from plain colors and metrics; a null value leaves the field
  /// to the theme, then the default.
  static GlassSwitchStyle styleFrom({
    Color? thumbColor,
    Color? activeTrackColor,
    Color? inactiveTrackColor,
    Color? focusColor,
    Color? hoverColor,
    GlassSwitchMetrics? metrics,
    GlassSwitchBuilder? builder,
  }) => GlassSwitchStyle(
    thumbColor: GlassStyle.allOrNull(thumbColor),
    activeTrackColor: GlassStyle.allOrNull(activeTrackColor),
    inactiveTrackColor: GlassStyle.allOrNull(inactiveTrackColor),
    focusColor: focusColor,
    hoverColor: hoverColor,
    metrics: metrics,
    builder: builder,
  );

  static const _defaults = GlassSwitchStyle(
    thumbColor: WidgetStatePropertyAll(Color(0xFFFFFFFF)),
    activeTrackColor: WidgetStatePropertyAll(GlassColors.systemGreen),
    inactiveTrackColor: WidgetStatePropertyAll(GlassColors.tertiaryLabel),
    metrics: GlassSwitchMetrics.ios,
  );

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(context, style, _defaults);
    final given = GlassTheme.givenStyle(context, style);
    return RawGlassSwitch(
      value: value,
      onChanged: onChanged,
      statesController: statesController,
      focusNode: focusNode,
      autofocus: autofocus,
      semanticLabel: semanticLabel,
      metrics: look.metrics!,
      builder:
          look.builder ??
          (context, details) => _defaultBody(
            context,
            details,
            look,
            tinted: given?.activeTrackColor != null,
          ),
    );
  }

  Widget _defaultBody(
    BuildContext context,
    GlassSwitchDetails details,
    GlassSwitchStyle look, {
    required bool tinted,
  }) {
    final states = details.states;
    final color = StateColors(context, states);
    final off = color(look.inactiveTrackColor);
    final on = color(look.activeTrackColor);
    final body = Stack(
      children: [
        Positioned.fill(
          child: GlassSwitchTrack(
            details: details,
            activeColor: on,
            inactiveColor: off,
            focusColor: look.focusColor,
            hoverColor: look.hoverColor,
          ),
        ),
        Positioned.fill(
          child: GlassSwitchLabels(
            details: details,
            barColor: tinted
                ? const Color(0xFF000000)
                : const Color(0xFFFFFFFF),
          ),
        ),
        Positioned.fill(
          child: GlassSwitchThumb(
            details: details,
            color: color(look.thumbColor),
          ),
        ),
      ],
    );
    return dimmedWhenDisabled(states, body);
  }
}

/// The marks On/Off Labels draws on a glass switch's track, a part of its
/// look a raw switch's builder may keep: a bar while the switch is on and a
/// ring while it is off.
///
/// It draws only while the user has turned On/Off Labels on
/// ([GlassTraits.onOffSwitchLabels]) and nothing otherwise. The marks follow
/// the switch's progress as it turns, without a rebuild. In a 63 x 28 switch
/// the bar is 1 x 10 points, 15 points from the leading end, and the ring is
/// 10 points across with a 1 point stroke, 15 points from the trailing end;
/// in another size they scale with its height. In a right-to-left context
/// they mirror.
///
/// It fills its box; put it in the switch's box over a [GlassSwitchTrack]
/// and under a [GlassSwitchThumb], which passes over the marks as it travels.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the marks' geometry, the
/// white bar, black on a track the app colors, and the ring's opacity.
///
/// See also:
///
///  * [GlassSwitchTrack], the track under it.
///  * [GlassSwitchThumb], the thumb over it.
///  * [RawGlassSwitch], whose builder may keep it.
class const GlassSwitchLabels({
  /// The switch, as its raw core describes it.
  required final GlassSwitchDetails details,

  /// The bar's color: white by default; UIKit draws it black on a track the
  /// app colors.
  final Color barColor = const Color(0xFFFFFFFF),

  /// The ring's color, or null for white at 0.7 opacity, at 1 under Increase
  /// Contrast ([GlassTraits.highContrast]).
  final Color? ringColor,
  super.key,
}) extends StatelessWidget {
  /// Draws the On/Off Labels marks of the switch [details] describes.
  this;

  @override
  Widget build(BuildContext context) {
    final traits = GlassTraits.of(context);
    if (!traits.onOffSwitchLabels) return const SizedBox.expand();
    return CustomPaint(
      size: Size.infinite,
      painter: _OnOffLabels(
        progress: details.progress,
        rtl: context.isRightToLeft,
        bar: barColor,
        ring:
            ringColor ??
            Color.fromRGBO(255, 255, 255, traits.highContrast ? 1 : 0.7),
      ),
    );
  }
}

class _OnOffLabels({
  required final MotionSelection<double> progress,
  required final bool rtl,
  required final Color bar,
  required final Color ring,
}) extends CustomPainter {
  this : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 28;
    final y = size.height / 2;
    double from(double leading) =>
        rtl ? size.width - leading * scale : leading * scale;
    if (progress.value >= 0.5) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(from(15), y),
          width: scale,
          height: 10 * scale,
        ),
        Paint()..color = bar,
      );
    } else {
      canvas.drawCircle(
        Offset(size.width - from(15), y),
        4.5 * scale,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = scale,
      );
    }
  }

  @override
  bool shouldRepaint(_OnOffLabels oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.rtl != rtl ||
      oldDelegate.bar != bar ||
      oldDelegate.ring != ring;
}

/// The track of a glass switch, a part of its look a raw switch's builder
/// may keep: a plain fill that turns from [inactiveColor] to [activeColor]
/// with the switch's progress, with its focus ring and hover response.
///
/// It draws no glass on any renderer; the thumb is what turns into glass.
///
/// It fills its box; put it under a [GlassSwitchThumb] in the switch's box.
///
/// See also:
///
///  * [GlassSwitchThumb], the thumb over it.
///  * [GlassSwitchLabels], the On/Off Labels marks over it.
///  * [RawGlassSwitch], whose builder may keep it.
class const GlassSwitchTrack({
  /// The switch, as its raw core describes it.
  required final GlassSwitchDetails details,

  /// The track's fill while on, resolved.
  required final Color activeColor,

  /// The track's fill while off, resolved.
  required final Color inactiveColor,

  /// The focus ring's color, or null for the renderer's.
  final Color? focusColor,

  /// The hover response's color, or null for the renderer's.
  final Color? hoverColor,
  super.key,
}) extends StatefulWidget {
  /// Draws the track of the switch [details] describes.
  this;

  @override
  State<GlassSwitchTrack> createState() => _GlassSwitchTrackState();
}

class _GlassSwitchTrackState() extends State<GlassSwitchTrack> {
  late MotionSelection<GlassFrame> _frame = _tint();

  // The colors are not motion reads, so a selection made for other colors
  // cannot notice them change.
  MotionSelection<GlassFrame> _tint() {
    final off = widget.inactiveColor;
    final on = widget.activeColor;
    final progress = widget.details.progress;
    return MotionSelection(
      () => GlassFrame(
        tint: Color.lerp(off, on, progress.value.clamp(0.0, 1.0)),
      ),
      clock: progress.clock,
    );
  }

  @override
  void didUpdateWidget(GlassSwitchTrack old) {
    super.didUpdateWidget(old);
    if (old.inactiveColor != widget.inactiveColor ||
        old.activeColor != widget.activeColor ||
        old.details.progress != widget.details.progress) {
      _frame = _tint();
    }
  }

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    role: GlassRole.track,
    states: widget.details.statesListenable,
    focusColor: widget.focusColor,
    hoverColor: widget.hoverColor,
    frame: _frame,
    child: const SizedBox.expand(),
  );
}

/// The thumb of a glass switch, a part of its look a raw switch's builder
/// may keep: a platter of [color] that a finger lifts into a clear lens,
/// where the switch's motion puts it.
///
/// It fills the switch's box and draws the thumb at [GlassSwitchDetails.thumb].
///
/// See also:
///
///  * [GlassSwitchTrack], the track under it.
///  * [GlassSwitchLabels], the On/Off Labels marks under it.
///  * [RawGlassSwitch], whose builder may keep it.
class const GlassSwitchThumb({
  /// The switch, as its raw core describes it.
  required final GlassSwitchDetails details,

  /// The resting thumb's color, resolved.
  final Color color = const Color(0xFFFFFFFF),
  super.key,
}) extends StatelessWidget {
  /// Draws the thumb of the switch [details] describes.
  this;

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    role: GlassRole.lens,
    lens: _thumbLens,
    glass: Glass.regular(tint: color),
    frame: details.thumb,
    child: const SizedBox.expand(),
  );
}
