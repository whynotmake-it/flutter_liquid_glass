import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/widgets/controls/selector_glass.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassSegmentedMetrics;
export 'package:apple_liquid_glass/raw.dart' show GlassSelectorDetails;

part 'package:apple_liquid_glass/src/widgets/controls/segmented_control.style.g.dart';

/// One segment of a [GlassSegmentedControl].
///
/// UIKit: a segment of `UISegmentedControl`. SwiftUI: a tagged view in a
/// `Picker`. Flutter: `ButtonSegment`.
///
/// See also:
///
///  * [GlassSegmentedControl], which shows its segments.
///  * `ButtonSegment`, the segment of Flutter's Material control.
@immutable
final class const GlassSegment<T>({
  /// The value the segment stands for.
  required final T value,

  /// What the segment shows, usually a [Text] or an icon.
  required final Widget label,

  /// Whether the segment can be selected (UIKit `setEnabled(_:forSegmentAt:)`).
  ///
  /// A disabled segment draws its label in a disabled gray and its icon at half
  /// alpha ([GlassSegmentedStyle.foregroundColor]); a touch on it selects
  /// nothing and the arrow keys skip it.
  final bool enabled = true,

  /// The width of the segment in points, or null to share the room with
  /// the other segments (UIKit `setWidth(_:forSegmentAt:)`).
  final double? width,

  /// What accessibility reads for the segment; null reads the text of its
  /// label: a [Text]'s, or an `Icon`'s semantic label.
  final String? semanticLabel,
}) {
  /// Creates a segment that stands for [value].
  this;
}

/// The look of a [GlassSegmentedControl], like Flutter's `ButtonStyle`.
///
/// [backgroundColor] and [thumbColor] are resolved against the control's
/// states, [foregroundColor] and [textStyle] against each segment's, which
/// include [WidgetState.selected], and [WidgetState.disabled] for a segment
/// that is itself disabled: a disabled control keeps its segments' looks
/// and draws at half opacity. A control looks a field up in its own
/// style, then in the theme's, then in its defaults, state by state: a
/// property that gives null for a state leaves that state to the next one.
///
/// See also:
///
///  * [GlassSegmentedControl], the control it styles.
///  * [GlassSegmentedMetrics], its geometry.
@immutable
class const GlassSegmentedStyle({
  /// The track (UIKit `backgroundColor`); [GlassColors.tertiarySystemFill]
  /// by default.
  final WidgetStateProperty<Color?>? backgroundColor,

  /// The resting lens (UIKit `selectedSegmentTintColor`); by default white, and
  /// in the dark [GlassColors.tertiaryLabel]'s dark colors, a white the track
  /// shows through.
  ///
  /// Measured on the iOS 27 simulator, with and without Increase Contrast
  /// (segmented control passport, "Recheck").
  final WidgetStateProperty<Color?>? thumbColor,

  /// The color of a segment's label; the label of [GlassTheme.colorsOf] by
  /// default, and a disabled gray for a disabled segment, in light, dark and
  /// light with Increase Contrast.
  ///
  /// An icon in a disabled segment draws in its enabled color at half its
  /// alpha, as UIKit dims a segment's image.
  ///
  /// Measured on the iOS 27.2 simulator: the disabled gray (segmented control
  /// passport, "Recheck"). Measured: the dimmed image (segmented control
  /// passport, "API gaps").
  final WidgetStateProperty<Color?>? foregroundColor,

  /// The text style of a segment's label: 13 points, regular, and medium when
  /// selected, by default. UIKit draws it in its own font, not a text style,
  /// so it keeps its size at every text size and the theme's text styles
  /// leave it.
  ///
  /// Measured on the iOS 27.2 simulator (segmented control passport,
  /// "Recheck").
  final WidgetStateProperty<TextStyle?>? textStyle,

  /// The ring inside a segment focused from the keyboard; null derives it
  /// from systemBlue as Flutter's Cupertino controls do, and a transparent
  /// color draws none.
  final Color? focusColor,

  /// What a mouse over a segment adds to its colors; null for the wash of
  /// a glass body at half a press's strength, and a transparent color
  /// shows none.
  final Color? hoverColor,

  /// The control's geometry: its height, the lens's inset and a segment's
  /// padding; null leaves it to the theme, then iOS's
  /// ([GlassSegmentedMetrics.ios]).
  ///
  /// The lens rests by it and lifts over its segment by iOS's points, and a
  /// [builder] lays out by it too. The labels keep [textStyle]'s size.
  ///
  /// Fidelity. Only iOS's metrics are measured; others move by the same
  /// laws ([GlassSegmentedMetrics]).
  final GlassSegmentedMetrics? metrics,

  /// Builds the control's look in place of the default one; the control then
  /// ignores [backgroundColor] and [thumbColor].
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassSelectorBuilder? builder,
}) extends GlassStyle<GlassSegmentedStyle> with _$GlassSegmentedStyle {
  /// Creates a style.
  this;
}

/// An iOS 27 segmented control: a row of segments, one of them selected
/// under a sliding lens.
///
/// UIKit: `UISegmentedControl`. SwiftUI: `Picker` with
/// `.pickerStyle(.segmented)`. Flutter: `CupertinoSlidingSegmentedControl`.
///
/// Pass one [GlassSegment] per choice, each with its value and label, and
/// the selected value as [groupValue] (null selects none); set it again in
/// [onChanged], or the control returns to it. With [onChanged] and
/// [onReselected] both null the control is disabled; a single
/// [GlassSegment] turns off through its `enabled`. Segments share the
/// width equally, or take their labels' widths with [proportionalWidth].
/// [style], usually built with [styleFrom], changes colors and label
/// styles, and its metrics the control's size.
///
/// ```dart
/// GlassSegmentedControl<String>(
///   segments: const [
///     GlassSegment(value: 'day', label: Text('Day')),
///     GlassSegment(value: 'week', label: Text('Week')),
///   ],
///   groupValue: range,
///   onChanged: (value) => setState(() => range = value),
/// )
/// ```
///
/// The track is a plain fill on every renderer, and the lens a plain
/// platter at rest. While a finger drags the lens, the liquid renderer
/// turns it into clear liquid glass and the fake renderer into blurred
/// glass; the flat renderer, which also draws when no `GlassScope` is
/// above, fades the platter and gives it a rim.
///
/// The lifted lens bends the labels under its rim but does not magnify them,
/// and the label inside it takes the selected style. The motion, keys and
/// semantics are [RawGlassSelector]'s with a [SegmentedSelectorLayout].
/// Labels follow neither the text size nor Bold Text, as UIKit's do up to the
/// largest accessibility size (segmented control passport, "Spec"), and a
/// segment is as wide as the wider of its label's regular and selected styles.
/// A disabled control draws at half opacity. Segments are told apart by their
/// values: a change of [segments] inside `withSpring` inserts and removes
/// segments as UIKit's `insertSegment` and `removeSegment` animate them, and
/// the lens moves with its segment ([RawGlassSelector.itemKeys]). Focused from
/// the keyboard, a segment draws Flutter's Cupertino focus ring inside its
/// cell, and a mouse over a segment washes its cell as a glass body's hover
/// does.
///
/// Fidelity. Measured on iOS 27: the lens that bends without magnifying
/// (segmented control passport, "Spec"), and on an iPhone 16 Pro the disabled
/// opacity in light and dark (segmented control passport, "Disabled").
/// Measured: the insert and remove of a segment (segmented control passport,
/// "Insert, remove and control sizes"). Not measured: the focus ring and hover
/// response, which are approximations of the platform.
///
/// See also:
///
///  * [RawGlassSelector], the core it is built on.
///  * [GlassSegmentedStyle], its look.
///  * `GlassTabBar`, the selector of an app's tabs.
///  * `CupertinoSlidingSegmentedControl`, Flutter's iOS control.
class GlassSegmentedControl<T> extends StatelessWidget {
  /// Creates a segmented control showing [groupValue] selected.
  const GlassSegmentedControl({
    required this.segments,
    required this.groupValue,
    required this.onChanged,
    this.onReselected,
    this.proportionalWidth = false,
    this.style,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    super.key,
  }) : _momentary = false;

  /// Creates a control whose segments act as buttons, as UIKit's `isMomentary`:
  /// none stays selected, a touch calls [onChanged] with its segment at its
  /// down, and the lens flashes on that segment, fading in as it grows, and
  /// leaves in one frame 0.2 s after the down
  /// ([SegmentedSelectorLayout.momentary]).
  ///
  /// Measured on the iOS 27.2 simulator (segmented API passport, "Taps, events
  /// and isMomentary").
  const GlassSegmentedControl.momentary({
    required this.segments,
    required this.onChanged,
    this.proportionalWidth = false,
    this.style,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    super.key,
  }) : groupValue = null,
       onReselected = null,
       _momentary = true;

  final bool _momentary;

  /// The segments, in reading order.
  final List<GlassSegment<T>> segments;

  /// The value of the selected segment, or null for none
  /// (`UISegmentedControl.noSegment`); see [RawGlassSelector.selectedIndex].
  final T? groupValue;

  /// Called with the value of the segment the user selects; with [onReselected]
  /// null too, the control is disabled.
  ///
  /// A control whose [groupValue] does not follow returns to it.
  final ValueChanged<T>? onChanged;

  /// Called with the selected segment's value when the user selects it
  /// again: to deselect it, set [groupValue] to null.
  final ValueChanged<T>? onReselected;

  /// Whether segments are as wide as their labels rather than equal (UIKit
  /// `apportionsSegmentWidthsByContent`).
  final bool proportionalWidth;

  /// The look, over the theme's and the control's defaults.
  final GlassSegmentedStyle? style;

  /// Where the control writes its states, or null for its own.
  final WidgetStatesController? statesController;

  /// The control's focus node, or null for its own.
  final FocusNode? focusNode;

  /// Whether the control takes focus when it first appears.
  final bool autofocus;

  /// What accessibility reads for the control as a whole.
  final String? semanticLabel;

  /// The lens's tint the control draws with no style: white, a translucent
  /// gray in the dark, each a little stronger under Increase Contrast.
  ///
  /// Measured on the iOS 27.2 simulator (segmented-control passport,
  /// "Spec"), for a raw selector's builder that keeps the stock lens.
  static const defaultThumbColor = GlassDynamicColor.withBrightnessAndContrast(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0x4CEBEBF5),
    highContrastColor: Color(0xFFFFFFFF),
    darkHighContrastColor: Color(0x60EBEBF5),
  );

  /// The color of a disabled segment's label the control draws with no
  /// style.
  ///
  /// Measured on the iOS 27.2 simulator (segmented-control passport,
  /// "Spec").
  static const defaultDisabledForegroundColor =
      GlassDynamicColor.withBrightnessAndContrast(
        color: Color(0x73868686),
        darkColor: Color(0x598C8C8C),
        highContrastColor: Color(0x73727272),
        darkHighContrastColor: Color(0x598C8C8C),
      );

  /// A segment's label the control draws with no style: 13 points regular.
  ///
  /// Measured on the iOS 27.2 simulator (segmented-control passport,
  /// "Spec").
  static const defaultTextStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
  );

  /// The selected segment's label the control draws with no style: 13
  /// points medium.
  ///
  /// Measured on the iOS 27.2 simulator (segmented-control passport,
  /// "Spec").
  static const defaultSelectedTextStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );

  /// A style from plain colors, text styles and metrics; a null value
  /// leaves the field to the theme, then the default.
  static GlassSegmentedStyle styleFrom({
    Color? backgroundColor,
    Color? thumbColor,
    Color? foregroundColor,
    TextStyle? textStyle,
    TextStyle? selectedTextStyle,
    Color? focusColor,
    Color? hoverColor,
    GlassSegmentedMetrics? metrics,
    GlassSelectorBuilder? builder,
  }) => GlassSegmentedStyle(
    backgroundColor: GlassStyle.allOrNull(backgroundColor),
    thumbColor: GlassStyle.allOrNull(thumbColor),
    foregroundColor: GlassStyle.allOrNull(foregroundColor),
    textStyle: textStyle == null && selectedTextStyle == null
        ? null
        : WidgetStateMapper<TextStyle?>({
            WidgetState.selected: selectedTextStyle,
            WidgetState.any: textStyle,
          }),
    focusColor: focusColor,
    hoverColor: hoverColor,
    metrics: metrics,
    builder: builder,
  );

  GlassSegmentedStyle _defaults(BuildContext context) => GlassSegmentedStyle(
    backgroundColor: const WidgetStatePropertyAll(
      GlassColors.tertiarySystemFill,
    ),
    thumbColor: const WidgetStatePropertyAll(defaultThumbColor),
    foregroundColor: WidgetStateMapper<Color?>({
      WidgetState.disabled: defaultDisabledForegroundColor,
      WidgetState.any: GlassTheme.colorsOf(context).label,
    }),
    textStyle: const WidgetStateMapper<TextStyle?>({
      WidgetState.selected: defaultSelectedTextStyle,
      WidgetState.any: defaultTextStyle,
    }),
    metrics: GlassSegmentedMetrics.ios,
  );

  int? get _selectedIndex {
    for (var i = 0; i < segments.length; i++) {
      if (segments[i].value == groupValue) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(context, style, _defaults(context));
    final onChanged = this.onChanged;
    final onReselected = this.onReselected;
    return RawGlassSelector(
      itemCount: segments.length,
      itemKeys: [for (final segment in segments) ValueKey<T>(segment.value)],
      selectedIndex: groupValue == null ? null : _selectedIndex,
      onChanged: onChanged == null
          ? null
          : (index) => onChanged(segments[index].value),
      onReselected: onReselected == null
          ? null
          : (index) => onReselected(segments[index].value),
      disabledItems: {
        for (var i = 0; i < segments.length; i++)
          if (!segments[i].enabled) i,
      },
      layout: SegmentedSelectorLayout(
        fixed: segments.any((segment) => segment.width != null)
            ? [for (final segment in segments) segment.width]
            : null,
        proportional: proportionalWidth,
        metrics: look.metrics!,
        momentary: _momentary,
      ),
      statesController: statesController,
      focusNode: focusNode,
      autofocus: autofocus,
      semanticLabel: semanticLabel,
      itemLabels: [
        for (final segment in segments)
          segment.semanticLabel ?? glassLabelTextOf(segment.label),
      ],
      itemBuilder: (context, item) => _SegmentLabel(
        segment: segments[item.index],
        look: look,
        states: item.states,
      ),
      builder:
          look.builder ??
          (context, details) => dimmedWhenDisabled(
            details.states,
            Stack(
              children: [
                Positioned.fill(
                  child: GlassSelectorBody(
                    details: details,
                    color: look.backgroundColor?.resolve(details.states),
                  ),
                ),
                details.items(
                  lens: GlassSelectorLens(
                    details: details,
                    color: look.thumbColor?.resolve(details.states),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

/// A segment's label in its style, as wide as the wider of its regular and
/// selected looks.
class const _SegmentLabel({
  required final GlassSegment<Object?> segment,
  required final GlassSegmentedStyle look,
  required final Set<WidgetState> states,
}) extends StatelessWidget {
  Widget _styled(
    BuildContext context,
    GlassTextScale scale,
    Set<WidgetState> states,
  ) {
    final color = StateColors(context, states)(look.foregroundColor);
    var iconColor = color;
    if (!segment.enabled) {
      final enabled = StateColors(
        context,
        states.difference({WidgetState.disabled}),
      )(look.foregroundColor);
      iconColor = enabled.withValues(alpha: enabled.a * 0.5);
    }
    return IconTheme.merge(
      data: IconThemeData(color: iconColor),
      child: DefaultTextStyle.merge(
        style: scale.resolve(
          look.textStyle!.resolve(states)!.copyWith(color: color),
        ),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        child: segment.label,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final states = segment.enabled
        ? this.states.difference({WidgetState.disabled})
        : this.states;
    final selected = states.contains(WidgetState.selected);
    final other = selected
        ? states.difference({WidgetState.selected})
        : {...states, WidgetState.selected};
    final scale = GlassTextScale.fixed(context, followsBoldText: false);
    final label = scale.apply(
      _WiderOf(
        shown: _styled(context, scale, states),
        other: _styled(context, scale, other),
      ),
    );
    return GlassHighlightPaint.held(
      heldStates: states,
      focusColor: look.focusColor,
      hoverColor: look.hoverColor,
      inside: true,
      wash: true,
      child: SizedBox.expand(
        child: Center(
          child: label,
        ),
      ),
    );
  }
}

enum _Look() {
  shown,
  other,
}

/// A label as wide as the wider of two looks, showing one of them, so a
/// segment keeps its width as it is selected.
class const _WiderOf({
  required final Widget shown,
  required final Widget other,
}) extends SlottedMultiChildRenderObjectWidget<_Look, RenderBox> {
  @override
  Iterable<_Look> get slots => _Look.values;

  @override
  Widget childForSlot(_Look slot) => switch (slot) {
    _Look.shown => shown,
    _Look.other => other,
  };

  @override
  _RenderWiderOf createRenderObject(BuildContext context) => _RenderWiderOf();

  @override
  _WiderOfElement createElement() => _WiderOfElement(this);
}

// The look that does not show is offstage to finders, as an IndexedStack's
// hidden children are.
class _WiderOfElement(_WiderOf super.widget)
    extends SlottedRenderObjectElement<_Look, RenderBox> {
  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    final shown = (widget as _WiderOf).shown;
    visitChildren((child) {
      if (identical(child.widget, shown)) visitor(child);
    });
  }
}

class _RenderWiderOf()
    extends RenderBox
    with SlottedContainerRenderObjectMixin<_Look, RenderBox> {
  RenderBox get _shown => childForSlot(_Look.shown)!;

  double _larger(double Function(RenderBox child) of) =>
      children.map(of).reduce(math.max);

  Size _sizeFor(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints constraints) sizeOf,
  ) {
    final loose = constraints.loosen();
    var wider = Size.zero;
    for (final child in children) {
      final size = sizeOf(child, loose);
      wider = Size(
        math.max(wider.width, size.width),
        math.max(wider.height, size.height),
      );
    }
    return constraints.constrain(wider);
  }

  static Offset _centered(Size child, Size within) =>
      Alignment.center.alongOffset(within - child as Offset);

  @override
  double computeMinIntrinsicWidth(double height) =>
      _larger((child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _larger((child) => child.getMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _larger((child) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _larger((child) => child.getMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeFor(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final loose = constraints.loosen();
    final own = _shown.getDryBaseline(loose, baseline);
    if (own == null) return null;
    return own +
        _centered(_shown.getDryLayout(loose), getDryLayout(constraints)).dy;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final own = _shown.getDistanceToActualBaseline(baseline);
    if (own == null) return null;
    return own + (_shown.parentData! as BoxParentData).offset.dy;
  }

  @override
  void performLayout() {
    size = _sizeFor(constraints, ChildLayoutHelper.layoutChild);
    for (final child in children) {
      (child.parentData! as BoxParentData).offset = _centered(child.size, size);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: (_shown.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (result, at) => _shown.hitTest(result, position: at),
      );

  @override
  void paint(PaintingContext context, Offset offset) => context.paintChild(
    _shown,
    offset + (_shown.parentData! as BoxParentData).offset,
  );

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitor(_shown);
}
