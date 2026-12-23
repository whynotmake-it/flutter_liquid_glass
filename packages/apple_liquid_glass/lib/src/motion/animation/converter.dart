import 'dart:math' as math;
import 'dart:ui'
    show Color, FontVariation, FontWeight, Offset, Radius, Rect, Size;

import 'package:apple_liquid_glass/src/motion/animation/rest.dart';
import 'package:flutter/painting.dart'
    show Alignment, BorderRadius, EdgeInsets, TextStyle;

/// Maps a value of type [T] to the doubles an animation moves and back.
///
/// Every component moves on the same animation. [restFor] is how far a
/// component may still swing from its target before the swing is
/// invisible.
///
/// See also:
///
///  * `MotionValue.converter`, which a value moves through.
///  * [TextStyleMotionConverter], the one for text styles.
///  * `Tween`, the Flutter way to say how a type interpolates.
abstract class const MotionConverter<T>() {
  /// Creates a converter.
  this;

  /// A plain double.
  ///
  /// Its unit is unknown, so it rests by its swing ([MotionRest.unitless]).
  static const MotionConverter<double> single = _DoubleConverter();

  /// A double in logical pixels, a position or a length, at rest within
  /// [MotionRest.length].
  static const MotionConverter<double> length = _DoubleConverter(
    MotionRest.length,
  );

  /// A double from 0 to 1, an opacity or a mix, at rest within
  /// [MotionRest.opacity].
  static const MotionConverter<double> opacity = _DoubleConverter(
    MotionRest.opacity,
  );

  /// An [Offset] as dx and dy, at rest within [MotionRest.length].
  static const MotionConverter<Offset> offset = _OffsetConverter();

  /// A [Size] as width and height, at rest within [MotionRest.length].
  static const MotionConverter<Size> size = _SizeConverter();

  /// A [Rect] as its left, top, right and bottom edges, at rest within
  /// [MotionRest.length].
  static const MotionConverter<Rect> rect = _RectConverter();

  /// A [Radius] as x and y, at rest within [MotionRest.length].
  static const MotionConverter<Radius> radius = _RadiusConverter();

  /// An sRGB [Color] as its alpha, red, green and blue channels, each
  /// clamped to 0..1 on the way back, at rest within [MotionRest.opacity].
  static const MotionConverter<Color> color = _ColorConverter();

  /// An [EdgeInsets] as left, top, right and bottom, at rest within
  /// [MotionRest.length].
  static const MotionConverter<EdgeInsets> edgeInsets = _EdgeInsetsConverter();

  /// A [BorderRadius] as the x and y radii of its four corners, at rest
  /// within [MotionRest.length].
  static const MotionConverter<BorderRadius> borderRadius =
      _BorderRadiusConverter();

  /// An [Alignment] as x and y, at rest within [MotionRest.opacity].
  static const MotionConverter<Alignment> alignment = _AlignmentConverter();

  /// The built-in converter for [T]; throws for a type without one.
  static MotionConverter<T> of<T>() {
    final MotionConverter<Object?> converter = switch (T) {
      const (double) => single,
      const (Offset) => offset,
      const (Size) => size,
      const (Rect) => rect,
      const (Radius) => radius,
      const (Color) => color,
      const (EdgeInsets) => edgeInsets,
      const (BorderRadius) => borderRadius,
      const (Alignment) => alignment,
      const (TextStyle) => const TextStyleMotionConverter(TextStyle()),
      _ => throw ArgumentError(
        'No built-in MotionConverter for $T; pass a converter.',
      ),
    };
    return converter as MotionConverter<T>;
  }

  /// The number of components a value has.
  int get dimensions;

  /// The swing of one component below which it counts as at rest, for a
  /// value whose largest swing since it last rested is [swing]; a converter
  /// that knows its unit answers the same for any [swing].
  double restFor(double swing);

  /// Writes the components of [value] into [out], starting at index 0.
  void write(T value, List<double> out);

  /// Reads a value from the components in [values].
  T read(List<double> values);
}

abstract class const _LengthConverter<T>() extends MotionConverter<T> {
  @override
  double restFor(double swing) => MotionRest.length;
}

class const _DoubleConverter([final double? _rest])
    extends MotionConverter<double> {
  @override
  double restFor(double swing) => _rest ?? MotionRest.unitless(swing);

  @override
  int get dimensions => 1;

  @override
  void write(double value, List<double> out) => out[0] = value;

  @override
  double read(List<double> values) => values[0];
}

class const _OffsetConverter() extends _LengthConverter<Offset> {
  @override
  int get dimensions => 2;

  @override
  void write(Offset value, List<double> out) {
    out[0] = value.dx;
    out[1] = value.dy;
  }

  @override
  Offset read(List<double> values) => Offset(values[0], values[1]);
}

class const _SizeConverter() extends _LengthConverter<Size> {
  @override
  int get dimensions => 2;

  @override
  void write(Size value, List<double> out) {
    out[0] = value.width;
    out[1] = value.height;
  }

  @override
  Size read(List<double> values) => Size(values[0], values[1]);
}

class const _RectConverter() extends _LengthConverter<Rect> {
  @override
  int get dimensions => 4;

  @override
  void write(Rect value, List<double> out) {
    out[0] = value.left;
    out[1] = value.top;
    out[2] = value.right;
    out[3] = value.bottom;
  }

  @override
  Rect read(List<double> values) =>
      Rect.fromLTRB(values[0], values[1], values[2], values[3]);
}

class const _RadiusConverter() extends _LengthConverter<Radius> {
  @override
  int get dimensions => 2;

  @override
  void write(Radius value, List<double> out) {
    out[0] = value.x;
    out[1] = value.y;
  }

  @override
  Radius read(List<double> values) => _radiusAt(values, 0);
}

/// The radius whose two axes start at [at], none of them below 0: a spring
/// overshoots a radius below 0, which an `RRect` refuses.
Radius _radiusAt(List<double> values, int at) => Radius.elliptical(
  math.max(values[at], 0),
  math.max(values[at + 1], 0),
);

class const _ColorConverter() extends MotionConverter<Color> {
  @override
  int get dimensions => 4;

  @override
  double restFor(double swing) => MotionRest.opacity;

  @override
  void write(Color value, List<double> out) => writeAt(value, out, 0);

  @override
  Color read(List<double> values) => readAt(values, 0, 1);

  /// Writes [color]'s channels into [out] from [at] on, zeros for none.
  static void writeAt(Color? color, List<double> out, int at) {
    out[at] = color?.a ?? 0;
    out[at + 1] = color?.r ?? 0;
    out[at + 2] = color?.g ?? 0;
    out[at + 3] = color?.b ?? 0;
  }

  /// The color whose channels, each times [scale], start at [at].
  static Color readAt(List<double> values, int at, double scale) => Color.from(
    alpha: (values[at] / scale).clamp(0, 1),
    red: (values[at + 1] / scale).clamp(0, 1),
    green: (values[at + 2] / scale).clamp(0, 1),
    blue: (values[at + 3] / scale).clamp(0, 1),
  );
}

class const _EdgeInsetsConverter() extends _LengthConverter<EdgeInsets> {
  @override
  int get dimensions => 4;

  @override
  void write(EdgeInsets value, List<double> out) {
    out[0] = value.left;
    out[1] = value.top;
    out[2] = value.right;
    out[3] = value.bottom;
  }

  @override
  EdgeInsets read(List<double> values) =>
      EdgeInsets.fromLTRB(values[0], values[1], values[2], values[3]);
}

class const _BorderRadiusConverter() extends _LengthConverter<BorderRadius> {
  @override
  int get dimensions => 8;

  @override
  void write(BorderRadius value, List<double> out) {
    out[0] = value.topLeft.x;
    out[1] = value.topLeft.y;
    out[2] = value.topRight.x;
    out[3] = value.topRight.y;
    out[4] = value.bottomRight.x;
    out[5] = value.bottomRight.y;
    out[6] = value.bottomLeft.x;
    out[7] = value.bottomLeft.y;
  }

  @override
  BorderRadius read(List<double> values) => BorderRadius.only(
    topLeft: _radiusAt(values, 0),
    topRight: _radiusAt(values, 2),
    bottomRight: _radiusAt(values, 4),
    bottomLeft: _radiusAt(values, 6),
  );
}

class const _AlignmentConverter() extends MotionConverter<Alignment> {
  @override
  int get dimensions => 2;

  @override
  double restFor(double swing) => MotionRest.opacity;

  @override
  void write(Alignment value, List<double> out) {
    out[0] = value.x;
    out[1] = value.y;
  }

  @override
  Alignment read(List<double> values) => Alignment(values[0], values[1]);
}

/// A [MotionConverter] for [TextStyle] that interpolates `fontSize`,
/// `fontWeight`, `letterSpacing`, `wordSpacing`, `height`,
/// `decorationThickness`, `color` and the OpenType [variationAxes] (such as
/// `wght`, `opsz` or `GRAD`) while keeping the non-numeric fields of [base]
/// (`fontFamily`, `decoration`, `fontFeatures` and the like).
///
/// A metric or color that neither the style nor [base] sets stays unset, so
/// a style merged over `DefaultTextStyle` still inherits it. One set on only
/// one side of a change switches halfway through, straight to its own value.
///
/// See also:
///
///  * [MotionConverter], the base of every converter.
///  * `MotionText`, which draws such a value without rebuilding.
final class const TextStyleMotionConverter(
  /// The base style whose non-numeric properties (`fontFamily`, `decoration`,
  /// `fontStyle`, etc.) are preserved on read-back.
  final TextStyle base, {

  /// OpenType variable-font axis tags (4-character strings such as `'wght'`,
  /// `'opsz'`, or `'GRAD'`) animated alongside the standard style metrics.
  final List<String> variationAxes = const [],
}) extends MotionConverter<TextStyle> {
  /// Creates a [TextStyle] converter grounded on [base].
  this;

  // The metrics, then the color's four channels, each times its presence:
  // a 1 where the style sets it and a 0 where it does not, the metrics'
  // first, then the color's. A metric is written in its unit times its
  // scale, so the whole value rests at MotionRest.opacity.
  static final int _color = _Metric.values.length;
  static final int _presence = _color + 4;
  static final int _colorPresence = _presence + _Metric.values.length;
  static final int _fixedDimensions = _colorPresence + 1;

  @override
  int get dimensions => _fixedDimensions + variationAxes.length;

  @override
  double restFor(double swing) => MotionRest.opacity;

  static double _variationValue(
    List<FontVariation>? variations,
    String axis,
    double fallback,
  ) {
    if (variations != null) {
      for (final variation in variations) {
        if (variation.axis == axis) return variation.value;
      }
    }
    return fallback;
  }

  @override
  void write(TextStyle value, List<double> out) {
    void metric(_Metric slot, double? amount) {
      out[slot.index] = (amount ?? 0) * slot.scale;
      out[_presence + slot.index] = amount == null ? 0 : 1;
    }

    metric(_Metric.fontSize, value.fontSize ?? base.fontSize);
    metric(
      _Metric.fontWeight,
      (value.fontWeight ?? base.fontWeight)?.value.toDouble(),
    );
    metric(_Metric.letterSpacing, value.letterSpacing ?? base.letterSpacing);
    metric(_Metric.wordSpacing, value.wordSpacing ?? base.wordSpacing);
    metric(_Metric.height, value.height ?? base.height);
    metric(
      _Metric.decorationThickness,
      value.decorationThickness ?? base.decorationThickness,
    );
    final color = value.color ?? base.color;
    _ColorConverter.writeAt(color, out, _color);
    out[_colorPresence] = color == null ? 0 : 1;
    for (var i = 0; i < variationAxes.length; i++) {
      final axis = variationAxes[i];
      final fallback = _variationValue(base.fontVariations, axis, 0);
      out[_fixedDimensions + i] =
          _variationValue(value.fontVariations, axis, fallback) * _Metric.axis;
    }
  }

  @override
  TextStyle read(List<double> values) {
    double? metric(_Metric slot) {
      final presence = values[_presence + slot.index];
      return presence < 0.5 ? null : values[slot.index] / presence / slot.scale;
    }

    final fontSize = metric(_Metric.fontSize);
    final weight = metric(_Metric.fontWeight);
    final height = metric(_Metric.height);
    final decorationThickness = metric(_Metric.decorationThickness);
    final colorPresence = values[_colorPresence];
    final color = colorPresence < 0.5
        ? null
        : _ColorConverter.readAt(values, _color, colorPresence);
    var variations = base.fontVariations;
    if (variationAxes.isNotEmpty) {
      final list = <FontVariation>[];
      if (base.fontVariations case final existing?) {
        for (final variation in existing) {
          if (!variationAxes.contains(variation.axis)) {
            list.add(variation);
          }
        }
      }
      for (var i = 0; i < variationAxes.length; i++) {
        list.add(
          FontVariation(
            variationAxes[i],
            values[_fixedDimensions + i] / _Metric.axis,
          ),
        );
      }
      variations = list;
    }
    return base.copyWith(
      fontSize: fontSize == null ? null : math.max(fontSize, 0),
      fontWeight: weight == null
          ? null
          : FontWeight.values[(weight / 100).round().clamp(1, 9) - 1],
      letterSpacing: metric(_Metric.letterSpacing),
      wordSpacing: metric(_Metric.wordSpacing),
      height: height != null && height > 0 ? height : null,
      decorationThickness: decorationThickness == null
          ? null
          : math.max(decorationThickness, 0),
      color: color,
      fontVariations: variations,
    );
  }
}

/// The numeric metrics of a [TextStyleMotionConverter], in the order of
/// their slots, each with the scale it is written at.
///
/// A length in pixels, and a variation axis in its own unit, rests within
/// about [MotionRest.length], 0.128; a weight within a sixth of its step of
/// 100. Powers of two read back exactly.
enum _Metric(final double scale) {
  fontSize(pixel),
  fontWeight(1 / 8192),
  letterSpacing(pixel),
  wordSpacing(pixel),
  height(1),
  decorationThickness(1);

  static const double pixel = 1 / 64;
  static const double axis = pixel;
}
