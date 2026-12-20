import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassStyle;

part 'package:apple_liquid_glass/src/widgets/controls/activity_indicator.style.g.dart';

/// How large a [GlassActivityIndicator] is.
///
/// Fidelity. Measured on the iOS 27.2 simulator: the medium and large sizes and
/// spokes (activity indicator passport, "Recheck").
enum GlassActivityIndicatorSize(
  /// The indicator's width and height.
  final double extent, {

  /// How far from the center a spoke starts and ends, its rounded ends
  /// included.
  required final double inner,

  /// How far from the center a spoke ends.
  required final double outer,

  /// The width of a spoke.
  required final double spoke,
}) {
  /// 14 points across: SwiftUI's mini and small `ProgressView`, spokes from 3
  /// to 7 points out, 2 wide.
  ///
  /// Measured on the iOS 27.2 simulator (activity indicator passport, "Caption
  /// and SwiftUI sizes").
  small(14, inner: 3, outer: 7, spoke: 2),

  /// 20 points across (`UIActivityIndicatorView.Style.medium`).
  medium(20, inner: 3.5, outer: 10.17, spoke: 2.5),

  /// 37 points across (`UIActivityIndicatorView.Style.large`).
  large(37, inner: 5.9, outer: 17.4, spoke: 5),
}

/// Builds the spokes of a glass activity indicator from [details]; it runs
/// when the indicator builds, not as the spokes turn.
typedef GlassActivityIndicatorBuilder = Widget Function(
  BuildContext context,
  GlassActivityIndicatorDetails details,
);

/// What a [GlassActivityIndicatorBuilder] builds an activity indicator's
/// spokes from.
///
/// See also:
///
///  * [GlassActivityIndicator], which describes its spokes with these.
///  * [GlassActivityIndicatorSpokes], the default spokes, a part a builder
///    may keep.
@immutable
final class const GlassActivityIndicatorDetails({
  /// The image of the turn shown, as it turns ([ActivityMotion.image]):
  /// where the brightest spoke stands, in half spokes, below
  /// [ActivityMotion.images].
  required final ValueListenable<int> image,

  /// How large the indicator is.
  required final GlassActivityIndicatorSize size,

  /// Whether it shows: false while it is stopped and hides when stopped.
  required final bool shown,
}) {
  /// Describes an activity indicator's spokes.
  this;
}

/// The look of a [GlassActivityIndicator]; a null field leaves it to the
/// theme's style, then the default.
///
/// See also:
///
///  * [GlassActivityIndicator], the indicator it styles.
///  * [GlassActivityIndicatorSpokes], the default look.
///  * [GlassThemeData.styles], where a theme keeps one.
@immutable
class const GlassActivityIndicatorStyle({
  /// The spokes' color; [GlassColors.secondaryLabel] by default.
  final Color? color,

  /// Builds the spokes in place of the default look, which then ignores the
  /// color.
  ///
  /// Null leaves it to the theme's builder, then
  /// [GlassActivityIndicatorSpokes].
  final GlassActivityIndicatorBuilder? builder,
}) extends GlassStyle<GlassActivityIndicatorStyle>
    with _$GlassActivityIndicatorStyle {
  /// Creates a style.
  this;
}

/// An iOS activity indicator: eight spokes whose brightest one turns
/// round while a task runs.
///
/// UIKit: `UIActivityIndicatorView`. SwiftUI: `ProgressView()`. Flutter:
/// `CupertinoActivityIndicator`.
///
/// ```dart
/// GlassActivityIndicator(animating: loading)
/// ```
///
/// It turns once every 0.8 s in 16 steps of half a spoke, the brightest
/// spoke followed by a tail of four that fades to the rest
/// ([ActivityMotion]). Stopped, it keeps the step it stopped on and turns
/// on from it, and with [hidesWhenStopped] draws nothing while stopped,
/// keeping its place; it shows and hides at once, with no fade. Its color
/// is the secondary label's by default, darker with Increase Contrast,
/// unless its [style] or the theme's says otherwise, and a style's builder
/// draws other spokes in place of [GlassActivityIndicatorSpokes]. Screen
/// readers read it as [semanticLabel] while it shows, whoever draws the
/// spokes. A [label] stands centered 6.33 points under it in the body style
/// and a [currentValueLabel] 2 points under the label in the caption style,
/// both in the secondary label color, as SwiftUI lays out a `ProgressView`
/// with labels; they stay while a stopped indicator hides.
///
/// Fidelity. Measured: the turn of 0.8 s in 16 steps (activity indicator
/// passport, "Spoke cycle"). Measured on the iOS 27.2 simulator: the sizes, the
/// spokes' geometry and the places of the labels (activity indicator passport,
/// "Recheck" and "Caption and SwiftUI sizes"). Measured on an iPhone 16 Pro:
/// the start and stop (activity indicator passport, "Device"). The brightness
/// of a spoke between two steps is this package's reading of UIKit's images.
///
/// See also:
///
///  * [GlassActivityIndicatorStyle], its look.
///  * `GlassProgressView`, for a task whose progress is known.
///  * `GlassSliverRefreshControl`, which spins while a pulled list refreshes.
///  * [ActivityMotion], the turn of its spokes.
class const GlassActivityIndicator({
  /// Whether it turns.
  final bool animating = true,

  /// How large it is.
  final GlassActivityIndicatorSize size = GlassActivityIndicatorSize.medium,

  /// Whether it draws nothing while it does not turn.
  final bool hidesWhenStopped = true,

  /// The look, over the theme's and the indicator's defaults.
  final GlassActivityIndicatorStyle? style,

  /// What screen readers read for it, or null for the localized loading
  /// label.
  final String? semanticLabel,

  /// What it waits for, shown under it, as SwiftUI's `label`.
  final Widget? label,

  /// The progress in words, shown under the [label], as SwiftUI's
  /// `currentValueLabel`.
  final Widget? currentValueLabel,
  super.key,
}) extends StatefulWidget {
  /// Creates an activity indicator.
  this;

  @override
  State<GlassActivityIndicator> createState() => _GlassActivityIndicatorState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty('animating', value: animating, ifFalse: 'stopped'),
      )
      ..add(
        EnumProperty<GlassActivityIndicatorSize>(
          'size',
          size,
          defaultValue: GlassActivityIndicatorSize.medium,
        ),
      )
      ..add(
        FlagProperty(
          'hidesWhenStopped',
          value: hidesWhenStopped,
          ifFalse: 'shows when stopped',
        ),
      )
      ..add(
        DiagnosticsProperty<GlassActivityIndicatorStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _GlassActivityIndicatorState() extends State<GlassActivityIndicator> {
  static const _defaults = GlassActivityIndicatorStyle(
    color: GlassColors.secondaryLabel,
  );

  late final _spin = ActivityMotion(clock: MotionClockScope.of(context));
  late final _image = _spin.select((spin) => spin.image);

  @override
  void initState() {
    super.initState();
    if (widget.animating) _spin.start(_spin.clock.now);
  }

  @override
  void didUpdateWidget(GlassActivityIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animating == oldWidget.animating) return;
    if (widget.animating) {
      _spin.start(_spin.clock.now);
    } else {
      _spin.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.animating || !widget.hidesWhenStopped;
    final look = GlassTheme.resolveStyle(context, widget.style, _defaults);
    final details = GlassActivityIndicatorDetails(
      image: _image,
      size: widget.size,
      shown: shown,
    );
    final spokes =
        look.builder?.call(context, details) ??
        GlassActivityIndicatorSpokes(
          details: details,
          color: GlassDynamicColor.resolve(look.color!, context),
        );
    // Its layer lets glass that reads the page hold what it drew while the
    // spokes turn somewhere else on it.
    final turning = VisibleTickerMode(
      child: MotionScope(motion: _spin, child: spokes),
    );
    final indicator = shown
        ? Semantics(
            label:
                widget.semanticLabel ??
                GlassLocalizations.of(context).loadingLabel,
            child: turning,
          )
        : turning;
    final label = widget.label;
    final value = widget.currentValueLabel;
    if (label == null && value == null) return indicator;
    final secondary = GlassTheme.colorsOf(context).secondaryLabel;
    Widget text(GlassTextRole role, Widget child) => GlassDefaultTextStyle(
      role: role,
      style: TextStyle(color: secondary),
      textAlign: TextAlign.center,
      child: child,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        indicator,
        if (label != null) ...[
          const SizedBox(height: _labelGap),
          text(GlassTextRole.body, label),
        ],
        if (value != null) ...[
          SizedBox(height: label == null ? _labelGap : _valueGap),
          text(GlassTextRole.caption1, value),
        ],
      ],
    );
  }
}

const double _labelGap = 6.33;
const double _valueGap = 2;

/// The spokes of a glass activity indicator, its default look and a part a
/// [GlassActivityIndicatorStyle.builder] may keep: eight spokes in [color],
/// each as bright as [ActivityMotion.brightness] gives it at
/// [GlassActivityIndicatorDetails.image], and nothing while the indicator
/// does not show ([GlassActivityIndicatorDetails.shown]).
///
/// It is [GlassActivityIndicatorSize.extent] square where its parent lets
/// it be.
///
/// See also:
///
///  * [GlassActivityIndicator], which draws it.
///  * [GlassActivityIndicatorStyle.builder], which may keep it.
class const GlassActivityIndicatorSpokes({
  /// The spokes, as their indicator describes them.
  required final GlassActivityIndicatorDetails details,

  /// The spokes' color, resolved.
  required final Color color,
  super.key,
}) extends LeafRenderObjectWidget {
  /// Draws the spokes [details] describes.
  this;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSpokes(
    image: details.image,
    size: details.size,
    color: color,
    shown: details.shown,
  )..following = followsMotion(context);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSpokes)
      ..image = details.image
      ..indicatorSize = details.size
      ..color = color
      ..shown = details.shown
      ..following = followsMotion(context);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassActivityIndicatorSize>('size', details.size))
      ..add(ColorProperty('color', color))
      ..add(
        FlagProperty('shown', value: details.shown, ifFalse: 'hidden'),
      );
  }
}

class _RenderSpokes({
  required var ValueListenable<int> _image,
  required var GlassActivityIndicatorSize _size,
  required var Color _color,
  required var bool _shown,
}) extends RenderBox with RenderMotionFollowMixin {
  this {
    motionFollow.hear([(_image, markNeedsPaint)]);
  }

  ValueListenable<int> get image => _image;
  set image(ValueListenable<int> value) {
    if (value == _image) return;
    _image = value;
    motionFollow.hear([(_image, markNeedsPaint)]);
    markNeedsPaint();
  }

  GlassActivityIndicatorSize get indicatorSize => _size;
  set indicatorSize(GlassActivityIndicatorSize value) {
    if (value == _size) return;
    _size = value;
    markNeedsLayoutForSizedByParentChange();
  }

  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  bool get shown => _shown;
  set shown(bool value) {
    if (value == _shown) return;
    _shown = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size.square(_size.extent));

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_shown) return;
    final canvas = context.canvas;
    final image = _image.value;
    final center = size.center(offset);
    final width = _size.spoke;
    final paint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < ActivityMotion.spokes; i++) {
      paint.color = _color.withValues(
        alpha: _color.a * ActivityMotion.brightness(i, image),
      );
      final angle = 2 * math.pi * i / ActivityMotion.spokes - math.pi / 2;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (_size.inner + width / 2),
        center + direction * (_size.outer - width / 2),
        paint,
      );
    }
  }
}
