import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/controls/progress_view.style.g.dart';

const double _labelGap = 4;

/// The kind of bar a [GlassProgressView] draws.
///
/// Fidelity. Measured: the heights of the two bars (progress view passport,
/// "Heights and track"). Measured on the iOS 27 simulator: the narrowest fill
/// of 8 points (progress view passport, "Spec").
enum GlassProgressViewKind(
  /// The bar's height.
  final double height, {

  /// The narrowest the fill draws, however little the progress.
  required final double minimumFill,
}) {
  /// A capsule 4 points tall over a gray track
  /// (`UIProgressView.Style.default`).
  standard(4, minimumFill: 8),

  /// A line 2.67 points tall with no track, as in a toolbar
  /// (`UIProgressView.Style.bar`).
  bar(2.67, minimumFill: 5.33),
}

/// Builds the bar of a glass progress view from [details]; it runs when the
/// view builds, not as the fill moves.
typedef GlassProgressViewBuilder = Widget Function(
  BuildContext context,
  GlassProgressViewDetails details,
);

/// What a [GlassProgressViewBuilder] builds a progress view's bar from.
///
/// See also:
///
///  * [GlassProgressView], which describes its bar with these.
///  * [GlassProgressBar], the default bar, a part a builder may keep.
@immutable
final class const GlassProgressViewDetails({
  /// The share of the bar the fill covers, 0 to 1, as it moves
  /// ([ProgressMotion.fraction]).
  required final ValueListenable<double> fraction,

  /// How strongly the fill shows, 0 to 1, as it fades in from 0 and out to
  /// it ([ProgressMotion.opacity]).
  required final ValueListenable<double> opacity,

  /// The kind of bar the view asks for.
  required final GlassProgressViewKind kind,

  /// The direction whose leading side the fill grows from.
  required final TextDirection direction,
}) {
  /// Describes a progress view's bar.
  this;
}

/// The look of a [GlassProgressView]; a null field leaves it to the theme's
/// style, then the default.
///
/// See also:
///
///  * [GlassProgressView], the view it styles.
///  * [GlassProgressBar], the default look.
///  * [GlassThemeData.styles], where a theme keeps one.
@immutable
class const GlassProgressViewStyle({
  /// The fill's color; the theme's primary color by default. Either dims
  /// with the tint, as under an alert ([GlassTintAdjustment]).
  final Color? progressColor,

  /// The track's color; by default 120, 120, 128 at 0.2 in light, 0.36 in
  /// dark and about 0.28 with Increase Contrast. The bar kind
  /// draws none.
  final Color? trackColor,

  /// Builds the bar in place of the default look, which then ignores the
  /// colors.
  ///
  /// Null leaves it to the theme's builder, then [GlassProgressBar].
  final GlassProgressViewBuilder? builder,
}) extends GlassStyle<GlassProgressViewStyle> with _$GlassProgressViewStyle {
  /// Creates a style.
  this;
}

/// An iOS progress bar: a fill that covers the bar as far as a task has
/// come.
///
/// UIKit: `UIProgressView`. SwiftUI: `ProgressView(value:)`. Flutter:
/// `LinearProgressIndicator`.
///
/// ```dart
/// GlassProgressView(value: downloaded / size)
/// ```
///
/// It is as wide as it is let be. With [animated] a change of [value]
/// moves at one bar a second, linearly, and at least 0.2 s where the fill
/// appears from 0 or goes to it, fading as it does; changes that overlap
/// add up, as UIKit's do ([ProgressMotion]). Without, it jumps. The fill
/// is never narrower than [GlassProgressViewKind.minimumFill] and is not
/// drawn at 0; it grows from the leading side, so from the right in a
/// right-to-left app. The fill takes the theme's primary color and the
/// track a gray of its own unless its [style] or the theme's says
/// otherwise, and a style's builder draws another bar in place of
/// [GlassProgressBar]. Screen readers read [semanticLabel] with the
/// progress as a percentage, whoever draws the bar. A [label] stands 4
/// points above the bar in the body style and a [currentValueLabel] 4
/// points under it in the caption style and the secondary label color,
/// both at the leading side, as SwiftUI lays out a `ProgressView` with
/// labels.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the colors in light, dark and
/// Increase Contrast and the places of the labels (progress view passport,
/// "Recheck" and "SwiftUI labels, circular determinate and sizes"). Measured on
/// an iPhone 16 Pro: the speed, the fade and the additive changes (progress
/// view passport, "Device"). Measured: the bars' heights (progress view
/// passport, "Heights and track"). The dark track under Increase Contrast is
/// not measured and keeps the dark one. [GlassProgressView.timer] runs as
/// SwiftUI's `ProgressView(timerInterval:)` is documented to, not measured, and
/// draws a frame each time its fill has grown by a pixel of an iPhone's screen,
/// none while it is off the screen: NEAR.
/// UIKit's track and progress images and `observedProgress` have no
/// counterpart.
///
/// See also:
///
///  * [GlassProgressViewStyle], its look.
///  * `GlassActivityIndicator`, for a task whose progress is unknown.
///  * [ProgressMotion], how its fill moves.
///  * `LinearProgressIndicator`, Flutter's Material bar.
class GlassProgressView extends StatefulWidget {
  /// Creates a progress bar at [value], from 0 to [total], as SwiftUI's
  /// `ProgressView(value:total:)`.
  const GlassProgressView({
    required this.value,
    this.total = 1,
    this.kind = GlassProgressViewKind.standard,
    this.animated = true,
    this.style,
    this.semanticLabel,
    this.label,
    this.currentValueLabel,
    super.key,
  }) : assert(total > 0, 'A progress has a total above 0.'),
       assert(value >= 0 && value <= total, 'A progress is from 0 to total.'),
       start = null,
       end = null,
       countsDown = false;

  /// Creates a progress bar that runs over the time from [start] to [end] at a
  /// constant speed, as SwiftUI's `ProgressView(timerInterval:countsDown:)`: it
  /// empties as the time passes when [countsDown], and fills otherwise.
  ///
  /// Built after [end], it stands at its end. Built before [start], it does
  /// not wait for it: it moves from then on and is there at [end], so build
  /// it when the interval starts. Screen readers hear the share it stood at
  /// when it was last built.
  const GlassProgressView.timer({
    required DateTime this.start,
    required DateTime this.end,
    this.countsDown = true,
    this.kind = GlassProgressViewKind.standard,
    this.style,
    this.semanticLabel,
    this.label,
    this.currentValueLabel,
    super.key,
  }) : value = 0,
       total = 1,
       animated = true;

  /// How far the task has come, from 0 to [total].
  final double value;

  /// The value of a finished task.
  final double total;

  /// Where a [GlassProgressView.timer] starts; null in a view of [value].
  final DateTime? start;

  /// Where a [GlassProgressView.timer] ends; null in a view of [value].
  final DateTime? end;

  /// Whether a [GlassProgressView.timer] empties as its time passes.
  final bool countsDown;

  /// The kind of bar it draws.
  final GlassProgressViewKind kind;

  /// Whether a change of [value] moves there or jumps.
  final bool animated;

  /// The look, over the theme's and the view's defaults.
  final GlassProgressViewStyle? style;

  /// What screen readers read for it, or null for nothing but its value.
  final String? semanticLabel;

  /// What the progress is of, shown above the bar, as SwiftUI's `label`.
  final Widget? label;

  /// The progress in words, shown under the bar, as SwiftUI's
  /// `currentValueLabel`.
  final Widget? currentValueLabel;

  /// The track: 120, 120, 128 at 0.2 in light, 0.36 in dark and about
  /// 0.28 with Increase Contrast.
  static const _track = GlassDynamicColor.withBrightnessAndContrast(
    color: Color(0x33787880),
    darkColor: Color(0x5C787880),
    highContrastColor: Color(0x47787880),
    darkHighContrastColor: Color(0x5C787880),
  );

  @override
  State<GlassProgressView> createState() => _GlassProgressViewState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('value', value))
      ..add(DoubleProperty('total', total, defaultValue: 1))
      ..add(DiagnosticsProperty<DateTime>('start', start, defaultValue: null))
      ..add(DiagnosticsProperty<DateTime>('end', end, defaultValue: null))
      ..add(
        FlagProperty('countsDown', value: countsDown, ifTrue: 'counts down'),
      )
      ..add(
        EnumProperty<GlassProgressViewKind>(
          'kind',
          kind,
          defaultValue: GlassProgressViewKind.standard,
        ),
      )
      ..add(
        FlagProperty('animated', value: animated, ifFalse: 'not animated'),
      )
      ..add(
        DiagnosticsProperty<GlassProgressViewStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _GlassProgressViewState() extends State<GlassProgressView> {
  late final MotionClock _clock = MotionClockScope.of(context);
  late final _motion = _start();
  late final _shownFraction = _motion.select((m) => m.fraction.valueAt(m.now));
  late final _shownOpacity = _motion.select((m) => m.opacity.valueAt(m.now));

  // The wall time and the motion time when it was made: a timer's now is
  // that wall time moved on by the motion clock, so a driven clock moves it.
  late final (DateTime, double) _made = (DateTime.now(), _clock.now);

  DateTime get _now {
    final (wall, time) = _made;
    final passed = (_clock.now - time) * Duration.microsecondsPerSecond;
    return wall.add(Duration(microseconds: passed.round()));
  }

  ProgressMotion _start() {
    final motion = ProgressMotion(progress: _fraction, clock: _clock);
    _runTimer(motion);
    return motion;
  }

  // A builder's fill may go round the view, which is the longest way it has.
  void _measured(double t, Size size) =>
      _motion.travel = size.longestSide * (_builds ? math.pi : 1);

  bool _builds = false;

  // The fraction the bar stands at now: of the value, or of the time.
  double get _fraction {
    final start = widget.start;
    final end = widget.end;
    if (start == null || end == null) return widget.value / widget.total;
    final span = end.difference(start).inMicroseconds;
    final passed = _now.difference(start).inMicroseconds;
    final share = span <= 0 ? 1.0 : (passed / span).clamp(0.0, 1.0);
    return widget.countsDown ? 1 - share : share;
  }

  void _runTimer(ProgressMotion motion) {
    final end = widget.end;
    if (widget.start == null || end == null) return;
    final left =
        end.difference(_now).inMicroseconds / Duration.microsecondsPerSecond;
    motion.run(
      _clock.now,
      _fraction,
      widget.countsDown ? 0 : 1,
      left.clamp(0, double.infinity),
    );
  }

  @override
  void didUpdateWidget(GlassProgressView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.start != null) {
      if (widget.start != oldWidget.start ||
          widget.end != oldWidget.end ||
          widget.countsDown != oldWidget.countsDown) {
        _runTimer(_motion);
      }
      return;
    }
    _motion.set(_fraction, animated: widget.animated);
  }

  @override
  Widget build(BuildContext context) {
    final bar = _bar(context);
    final label = widget.label;
    final value = widget.currentValueLabel;
    if (label == null && value == null) return bar;
    final colors = GlassTheme.colorsOf(context);
    Widget text(GlassTextRole role, Color color, Widget child) =>
        GlassDefaultTextStyle(
          role: role,
          style: TextStyle(color: color),
          child: child,
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          text(GlassTextRole.body, colors.label, label),
          const SizedBox(height: _labelGap),
        ],
        bar,
        if (value != null) ...[
          const SizedBox(height: _labelGap),
          text(GlassTextRole.caption1, colors.secondaryLabel, value),
        ],
      ],
    );
  }

  static GlassProgressViewStyle _defaults(BuildContext context) =>
      GlassProgressViewStyle(
        progressColor:
            GlassTheme.primaryColorOf(context) ?? GlassColors.systemBlue,
        trackColor: GlassProgressView._track,
      );

  Widget _bar(BuildContext context) {
    final look = GlassTheme.resolveStyle(
      context,
      widget.style,
      _defaults(context),
    );
    final builder = look.builder;
    _builds = builder != null;
    final details = GlassProgressViewDetails(
      fraction: _shownFraction,
      opacity: _shownOpacity,
      kind: widget.kind,
      direction: Directionality.of(context),
    );
    return Semantics(
      label: widget.semanticLabel,
      value: GlassLocalizations.of(context).percentValue(_fraction),
      // Its layer keeps what the bar grows by out of the page's picture, which
      // glass may be reading.
      child: VisibleTickerMode(
        child: MotionScope(
          motion: _motion,
          child: MotionMeasure(
            onSize: _measured,
            child:
                builder?.call(context, details) ??
                GlassProgressBar(
                  details: details,
                  progressColor: GlassTheme.tintOf(
                    context,
                    color: look.progressColor,
                  ),
                  trackColor: GlassDynamicColor.resolve(
                    look.trackColor!,
                    context,
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

/// The bar of a glass progress view, its default look and a part a
/// [GlassProgressViewStyle.builder] may keep: the fill in [progressColor]
/// as far as [GlassProgressViewDetails.fraction], never narrower than the
/// kind's [GlassProgressViewKind.minimumFill] and not drawn at 0, fading
/// with [GlassProgressViewDetails.opacity] and growing from the leading
/// side, over a capsule track in [trackColor] where the kind is
/// [GlassProgressViewKind.standard].
///
/// It is as wide as it is let be and the kind's
/// [GlassProgressViewKind.height] tall; a builder that wants a bar of
/// another height draws its own.
///
/// See also:
///
///  * [GlassProgressView], which draws it.
///  * [GlassProgressViewStyle.builder], which may keep it.
class const GlassProgressBar({
  /// The bar, as its progress view describes it.
  required final GlassProgressViewDetails details,

  /// The fill's color, resolved.
  required final Color progressColor,

  /// The track's color, resolved, or null for no track; the bar kind draws
  /// none.
  final Color? trackColor,
  super.key,
}) extends StatelessWidget {
  /// Draws the bar [details] describes.
  this;

  @override
  Widget build(BuildContext context) {
    final kind = details.kind;
    return SizedBox(
      width: double.infinity,
      height: kind.height,
      child: CustomPaint(
        painter: _ProgressPainter(
          fraction: details.fraction,
          opacity: details.opacity,
          kind: kind,
          fill: progressColor,
          track: kind == GlassProgressViewKind.bar ? null : trackColor,
          direction: details.direction,
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassProgressViewKind>('kind', details.kind))
      ..add(ColorProperty('progressColor', progressColor))
      ..add(ColorProperty('trackColor', trackColor, defaultValue: null));
  }
}

class _ProgressPainter({
  required final ValueListenable<double> fraction,
  required final ValueListenable<double> opacity,
  required final GlassProgressViewKind kind,
  required final Color fill,
  required final Color? track,
  required final TextDirection direction,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([fraction, opacity]));

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = this.track;
    if (track != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, radius),
        Paint()..color = track,
      );
    }
    final shown = opacity.value.clamp(0.0, 1.0);
    if (shown <= 0) return;
    final width = math.min(
      size.width,
      math.max(kind.minimumFill, fraction.value * size.width),
    );
    final left = direction == TextDirection.rtl ? size.width - width : 0.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 0, width, size.height),
        radius,
      ),
      Paint()..color = fill.withValues(alpha: fill.a * shown),
    );
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) =>
      fraction != oldDelegate.fraction ||
      opacity != oldDelegate.opacity ||
      kind != oldDelegate.kind ||
      fill != oldDelegate.fill ||
      track != oldDelegate.track ||
      direction != oldDelegate.direction;
}
