import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/surfaces/highlight.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassSliderMetrics;
export 'package:apple_liquid_glass/raw.dart' show GlassSliderDetails;

part 'package:apple_liquid_glass/src/widgets/controls/slider.style.g.dart';

/// The look of a [GlassSlider], like Flutter's `ButtonStyle`.
///
/// A [WidgetStateProperty] field is resolved against the slider's states, and
/// every other field holds one value for all of them. A slider looks a field
/// up in its own style, then in the theme's, then in its defaults, state by
/// state: a property that gives null for a state leaves that state to the
/// next one. [merge] combines two styles the same way.
///
/// See also:
///
///  * [GlassSlider], the slider it styles.
///  * [GlassSliderMetrics], its geometry.
@immutable
class const GlassSliderStyle({
  /// The fill of the resting thumb (UIKit `thumbTintColor`); white in both
  /// appearances by default.
  ///
  /// Measured on iOS 27 (slider passport, "Spec").
  final WidgetStateProperty<Color?>? thumbColor,

  /// The track below the value (UIKit `minimumTrackTintColor`); the theme's
  /// primary color by default, else [GlassColors.systemBlue].
  final WidgetStateProperty<Color?>? activeTrackColor,

  /// The track above the value (UIKit `maximumTrackTintColor`); by default
  /// black or white at 10 percent.
  ///
  /// Measured on iOS 27 (slider passport, "Spec").
  final WidgetStateProperty<Color?>? inactiveTrackColor,

  /// The tick marks of a stepped slider; by default 0xC6C6C8 in light and
  /// 0x38383A in dark.
  ///
  /// Measured on iOS 27 (slider passport, "Spec").
  final WidgetStateProperty<Color?>? tickColor,

  /// The ring around the thumb of a slider focused from the keyboard; null
  /// derives it from the thumb's color as Flutter's Cupertino controls do,
  /// from systemBlue for a white or gray thumb, and a transparent color
  /// draws none.
  final Color? focusColor,

  /// What a mouse over the slider adds to its track and thumb; null for a
  /// pressed glass's wash at half strength, and a transparent color shows
  /// none.
  final Color? hoverColor,

  /// The slider's geometry: its box, its track, its thumb at rest and lifted
  /// and its ticks; null leaves it to the theme, then iOS's
  /// ([GlassSliderMetrics.ios]).
  ///
  /// The thumb's travel and the rubber band follow it, and a [builder] lays out
  /// by it too.
  ///
  /// Fidelity. Only iOS's metrics are measured; others carry the measured
  /// motion scaled to their box.
  final GlassSliderMetrics? metrics,

  /// Builds the slider's look in place of the default one; the slider then
  /// ignores the other fields but [metrics], which still lays it out, and
  /// [activeTrackColor], still the color of the labels at its ends.
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassSliderBuilder? builder,
}) extends GlassStyle<GlassSliderStyle> with _$GlassSliderStyle {
  /// Creates a style.
  this;
}

/// An iOS 27 slider: a value between [min] and [max], set by dragging a
/// thumb that turns into glass.
///
/// UIKit: `UISlider`. SwiftUI: `Slider`. Flutter: `CupertinoSlider`.
///
/// The app holds the value: pass it as [value] and set it again in [onChanged];
/// a null [onChanged] disables the slider. [onChangeStart] and [onChangeEnd]
/// bracket a drag. With [ticks] the value snaps to evenly spaced stops, and
/// [animated] moves the thumb to a new [value] from outside on a spring instead
/// of jumping. [style], usually built with [styleFrom], changes its colors, and
/// its metrics the slider's size. It fills the width it is given, or takes 200
/// points without a bounded width. [minimumValueLabel] and [maximumValueLabel]
/// stand at its ends, at their own size, in the slider's tint and 11 points
/// from the track, which runs between them; without [showsThumb] it is a 7
/// point track with no thumb (UIKit's value images and thumbless style).
///
/// ```dart
/// GlassSlider(
///   value: volume,
///   onChanged: (value) => setState(() => volume = value),
/// )
/// ```
///
/// The track and the fill are plain fills on every renderer, and the thumb
/// an opaque platter at rest. While a finger lifts the thumb, the liquid
/// renderer turns it into liquid glass and the fake renderer into blurred
/// glass; the flat renderer, which also draws when no `GlassScope` is
/// above, fades the platter and gives it a rim.
///
/// Its touch, keys, haptics and motion are [RawGlassSlider]'s. A disabled
/// slider draws at half opacity. Focused from the keyboard its thumb draws
/// the renderer's focus ring, and under a mouse its track and thumb take
/// the renderer's hover response.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the 11 points beside the value
/// labels and the 7 point thumbless track (slider passport, "Value images,
/// thumbless, SwiftUI labels and sizes"). Measured on an iPhone 16 Pro: the
/// disabled opacity, in light and dark (slider passport, "Disabled"). The 200
/// point width and the focus ring and hover response are not measured; the
/// latter two are approximations of the platform.
///
/// See also:
///
///  * [RawGlassSlider], the core it is built on.
///  * [GlassSliderStyle], its look.
///  * `GlassStepper`, which steps a value instead.
///  * `CupertinoSlider`, Flutter's iOS slider.
class const GlassSlider({
  /// The value shown.
  ///
  /// See [RawGlassSlider.value].
  required final double value,

  /// Called with each new value as the user sets it; null disables the slider.
  ///
  /// See [RawGlassSlider.onChanged].
  required final ValueChanged<double>? onChanged,

  /// Called with the value as the user starts to set it.
  ///
  /// See [RawGlassSlider.onChangeStart].
  final ValueChanged<double>? onChangeStart,

  /// Called with the final value once the user is done.
  ///
  /// See [RawGlassSlider.onChangeEnd].
  final ValueChanged<double>? onChangeEnd,

  /// The value at the track's start.
  ///
  /// See [RawGlassSlider.min].
  final double min = 0,

  /// The value at the track's end.
  ///
  /// See [RawGlassSlider.max].
  final double max = 1,

  /// The number of stops the value snaps to; below two it is continuous.
  ///
  /// See [RawGlassSlider.ticks].
  final int ticks = 0,

  /// The value the fill starts from, or null for [min].
  ///
  /// See [RawGlassSlider.neutralValue].
  final double? neutralValue,

  /// Whether the value snaps to [ticks].
  ///
  /// See [RawGlassSlider.snapsToTicks].
  final bool snapsToTicks = true,

  /// The least a drag can take the value to.
  ///
  /// See [RawGlassSlider.enabledMin].
  final double? enabledMin,

  /// The most a drag can take the value to.
  ///
  /// See [RawGlassSlider.enabledMax].
  final double? enabledMax,

  /// How much a key or a screen reader's step changes the value.
  ///
  /// See [RawGlassSlider.adjustmentStep].
  final double? adjustmentStep,

  /// Whether a new [value] from outside moves the thumb on a spring instead of
  /// jumping.
  ///
  /// See [RawGlassSlider.animated].
  final bool animated = false,

  /// The look, over the theme's and the slider's defaults.
  final GlassSliderStyle? style,

  /// Where the slider writes its states, or null for its own.
  final WidgetStatesController? statesController,

  /// The slider's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the slider takes focus when it first appears.
  final bool autofocus = false,

  /// What accessibility reads for the slider.
  final String? semanticLabel,

  /// Formats the value screen readers read.
  ///
  /// See [RawGlassSlider.semanticFormatterCallback].
  final String Function(double value)? semanticFormatterCallback,

  /// What stands at the minimum end, at its own size, usually an icon (UIKit
  /// `minimumValueImage`, SwiftUI `minimumValueLabel`): icons take the slider's
  /// tint, and the track ends 11 points from it.
  ///
  /// Screen readers skip it.
  final Widget? minimumValueLabel,

  /// What stands at the maximum end, as [minimumValueLabel] does.
  final Widget? maximumValueLabel,

  /// Whether the thumb shows.
  ///
  /// See [RawGlassSlider.showsThumb].
  final bool showsThumb = true,
  super.key,
}) extends StatefulWidget {
  /// Creates a slider showing [value] between [min] and [max].
  this;

  /// A style from plain colors and metrics; a null value leaves the field
  /// to the theme, then the default.
  static GlassSliderStyle styleFrom({
    Color? thumbColor,
    Color? activeTrackColor,
    Color? inactiveTrackColor,
    Color? tickColor,
    Color? focusColor,
    Color? hoverColor,
    GlassSliderMetrics? metrics,
    GlassSliderBuilder? builder,
  }) => GlassSliderStyle(
    thumbColor: GlassStyle.allOrNull(thumbColor),
    activeTrackColor: GlassStyle.allOrNull(activeTrackColor),
    inactiveTrackColor: GlassStyle.allOrNull(inactiveTrackColor),
    tickColor: GlassStyle.allOrNull(tickColor),
    focusColor: focusColor,
    hoverColor: hoverColor,
    metrics: metrics,
    builder: builder,
  );

  /// The track's color past the value by default: black at 0.1, white at 0.1 in
  /// dark; a raw slider's look that keeps the stock track takes it.
  ///
  /// Measured on iOS 27 (slider passport, "Spec").
  static const defaultInactiveTrackColor = GlassDynamicColor.withBrightness(
    color: Color(0x1A000000),
    darkColor: Color(0x1AFFFFFF),
  );

  /// The stops' color by default; a raw slider's look that keeps the stock
  /// track takes it.
  ///
  /// Measured on iOS 27 (slider passport, "Spec").
  static const defaultTickColor = GlassDynamicColor.withBrightness(
    color: Color(0xFFC6C6C8),
    darkColor: Color(0xFF38383A),
  );

  @override
  State<GlassSlider> createState() => _GlassSliderState();
}

/// The space between a value label and the track, in points: UIKit's 11
/// beside its value images (iOS 27.2 simulator).
const double _labelGap = 11;

class _GlassSliderState() extends State<GlassSlider> {
  GlassSliderStyle? _look;
  late GlassSliderBuilder _builder;

  // One builder per look: the core keeps the look it built until the
  // builder changes, so a style or theme change reaches it through a new
  // builder.
  GlassSliderBuilder _builderFor(GlassSliderStyle look) {
    if (look == _look) return _builder;
    _look = look;
    return _builder =
        look.builder ??
        (context, details) => _SliderLook(details: details, look: look);
  }

  static GlassSliderStyle _defaults(BuildContext context) => GlassSliderStyle(
    thumbColor: const WidgetStatePropertyAll(Color(0xFFFFFFFF)),
    activeTrackColor: WidgetStatePropertyAll(GlassTheme.tintOf(context)),
    inactiveTrackColor: const WidgetStatePropertyAll(
      GlassSlider.defaultInactiveTrackColor,
    ),
    tickColor: const WidgetStatePropertyAll(GlassSlider.defaultTickColor),
    metrics: GlassSliderMetrics.ios,
  );

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(
      context,
      widget.style,
      _defaults(context),
    );
    final slider = RawGlassSlider(
      value: widget.value,
      onChanged: widget.onChanged,
      onChangeStart: widget.onChangeStart,
      onChangeEnd: widget.onChangeEnd,
      min: widget.min,
      max: widget.max,
      ticks: widget.ticks,
      neutralValue: widget.neutralValue,
      snapsToTicks: widget.snapsToTicks,
      enabledMin: widget.enabledMin,
      enabledMax: widget.enabledMax,
      adjustmentStep: widget.adjustmentStep,
      animated: widget.animated,
      statesController: widget.statesController,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      semanticLabel: widget.semanticLabel,
      semanticFormatterCallback: widget.semanticFormatterCallback,
      showsThumb: widget.showsThumb,
      metrics: look.metrics!,
      builder: _builderFor(look),
    );
    final minimum = widget.minimumValueLabel;
    final maximum = widget.maximumValueLabel;
    if (minimum == null && maximum == null) return slider;
    final tint = GlassTheme.givenStyle(
      context,
      widget.style,
    )?.activeTrackColor?.resolve(const <WidgetState>{});
    final states = {if (widget.onChanged == null) WidgetState.disabled};
    Widget label(Widget child) => ExcludeSemantics(
      child: IconTheme.merge(
        data: IconThemeData(
          color: GlassTheme.tintOf(context, color: tint),
        ),
        child: dimmedWhenDisabled(states, child),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        mainAxisSize: constraints.hasBoundedWidth
            ? MainAxisSize.max
            : MainAxisSize.min,
        children: [
          if (minimum != null) ...[
            label(minimum),
            const SizedBox(width: _labelGap),
          ],
          if (constraints.hasBoundedWidth) Expanded(child: slider) else slider,
          if (maximum != null) ...[
            const SizedBox(width: _labelGap),
            label(maximum),
          ],
        ],
      ),
    );
  }
}

/// A small lens that shows its track unchanged under it, and rests on a
/// shadow: black at 0.14, a Gaussian of sigma 5, 1 pt down.
///
/// Measured on the iPhone 16 Pro references: under a resting thumb the
/// light page reads 224, 233 and 238 of 242 at 0.3, 3 and 6.7 pt below it,
/// where this shadow under a straight edge gives 223, 230 and 238. Neither
/// a switch's thumb nor a selection casts one at rest.
const _thumbLens = GlassLens.sliderThumb(
  restingShadow: BoxShadow(
    color: Color(0x24000000),
    offset: Offset(0, 1),
    // A sigma of 5 (BoxShadow.convertRadiusToSigma).
    blurRadius: 7.794,
  ),
);

class const _SliderLook({
  required final GlassSliderDetails details,
  required final GlassSliderStyle look,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final states = details.states;
    final color = StateColors(context, states);
    return dimmedWhenDisabled(
      states,
      Stack(
        children: [
          Positioned.fill(
            child: GlassSliderTrack(
              details: details,
              inactiveColor: color(look.inactiveTrackColor),
              activeColor: color(look.activeTrackColor),
              tickColor: color(look.tickColor),
              hoverColor: look.hoverColor,
            ),
          ),
          if (details.showsThumb)
            Positioned.fill(
              child: GlassSliderThumb(
                details: details,
                color: color(look.thumbColor),
                focusColor: look.focusColor,
                hoverColor: look.hoverColor,
              ),
            ),
        ],
      ),
    );
  }
}

/// The track of a glass slider with its fill and ticks, a part of its look
/// a raw slider's builder may keep: a plain fill of [inactiveColor] along
/// the track and of [activeColor] up to the value, where the slider's motion
/// puts them, and [tickColor] dots at its stops.
///
/// It draws no glass on any renderer; the thumb is what turns into glass. It
/// fills the slider's box. The hover response shows on it as on every part;
/// the focus ring goes around the thumb alone.
///
/// See also:
///
///  * [GlassSliderThumb], the thumb over it.
///  * [RawGlassSlider], whose builder may keep it.
class const GlassSliderTrack({
  /// The slider, as its raw core describes it.
  required final GlassSliderDetails details,

  /// The track's color past the value, resolved.
  required final Color inactiveColor,

  /// The fill's color up to the value, resolved.
  required final Color activeColor,

  /// The color of the stops' dots, resolved.
  required final Color tickColor,

  /// The hover response's color, or null for the renderer's.
  final Color? hoverColor,
  super.key,
}) extends StatelessWidget {
  /// Draws the track of the slider [details] describes.
  this;

  @override
  Widget build(BuildContext context) {
    Widget surface(MotionSelection<GlassFrame> frame, Color tint) =>
        Positioned.fill(
          child: GlassSurface.live(
            role: GlassRole.track,
            glass: Glass.regular(tint: tint),
            frame: frame,
            states: details.statesListenable,
            focusColor: GlassHighlightsInternal.noRing,
            hoverColor: hoverColor,
            child: const SizedBox.expand(),
          ),
        );
    return Stack(
      children: [
        surface(details.track, inactiveColor),
        surface(details.fill, activeColor),
        if (details.ticks.isNotEmpty)
          Positioned.fill(
            child: CustomPaint(
              painter: _TickPainter(
                details.ticks,
                details.metrics.tickSize,
                tickColor,
              ),
            ),
          ),
      ],
    );
  }
}

/// The thumb of a glass slider, a part of its look a raw slider's builder
/// may keep: a platter of [color] on a soft shadow that a finger lifts into
/// a clear lens, where the slider's motion puts it, with the slider's focus
/// ring around it.
///
/// It fills the slider's box and draws the thumb at the details' thumb.
///
/// See also:
///
///  * [GlassSliderTrack], the track under it.
///  * [RawGlassSlider], whose builder may keep it.
class const GlassSliderThumb({
  /// The slider, as its raw core describes it.
  required final GlassSliderDetails details,

  /// The resting thumb's color, resolved.
  final Color color = const Color(0xFFFFFFFF),

  /// The focus ring's color, or null for the renderer's.
  final Color? focusColor,

  /// The hover response's color, or null for the renderer's.
  final Color? hoverColor,
  super.key,
}) extends StatelessWidget {
  /// Draws the thumb of the slider [details] describes.
  this;

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    role: GlassRole.lens,
    lens: _thumbLens,
    glass: Glass.regular(tint: color),
    frame: details.thumb,
    states: details.statesListenable,
    focusColor: focusColor,
    hoverColor: hoverColor,
    child: const SizedBox.expand(),
  );
}

class _TickPainter(
  final List<Offset> ticks,
  final double diameter,
  final Color color,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    paint.color = color;
    for (final center in ticks) {
      canvas.drawCircle(center, diameter / 2, paint);
    }
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) =>
      !listEquals(oldDelegate.ticks, ticks) ||
      oldDelegate.diameter != diameter ||
      oldDelegate.color != color;
}
