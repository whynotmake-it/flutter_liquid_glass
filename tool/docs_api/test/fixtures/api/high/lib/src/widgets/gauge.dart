import 'package:low/low.dart';

/// What a gauge measures.
enum Unit {
  /// Metres.
  metre(1, 'm'),

  /// Feet.
  foot(0.3048, 'ft');

  const Unit(this.ratio, this.sign);

  /// Metres per unit.
  final double ratio;

  /// Its sign.
  final String sign;
}

/// Something with a gauge.
abstract interface class Gauged {
  /// What it is measured in, a [Unit] times [Shape.scale] or [_hidden].
  Unit get unit;
}

const _hidden = 0;

/// Shows a value in [unit]; see [Gauge.count], [new Gauge] and [Missing].
///
/// The [shape]: any [Shape].
class Gauge implements Gauged {
  /// Creates a gauge.
  const Gauge({this.shape, this.unit = Unit.metre, int level = 0})
    : _level = level;

  /// A gauge that counts to [level].
  const Gauge.count(int level) : this(level: level);

  /// Its shape.
  final Shape? shape;

  @override
  final Unit unit;

  final int _level;

  /// Its level, from 0.
  int get level => _level;

  set level(int value) {}

  /// How many it counts.
  int get count => 0;

  /// The largest it shows.
  static const largest = 100;

  /// The scale of a new gauge.
  static const scale = _scale;

  static const _scale = 2;

  @override
  bool operator ==(Object other) => true;

  @override
  int get hashCode => 0;

  /// Moves to [value] at once. The [jump] skips the way:
  ///
  ///  * a [long] way only.
  void move(int value, {bool jump = false, bool long = false}) {}

  /// Turns by [angle] through [shape], [turned] when it is done.
  void turn({
    int angle = _scale,
    Unit unit = _unit,
    Gauge shape = _new,
    void Function() turned = _nothing,
  }) {}

  static const _unit = Unit.foot;
  static const _new = Gauge();
  static void _nothing() {}
}

mixin _$StyledGauge on Gauge {
  /// A copy with the given fields replaced.
  StyledGauge copyWith({Shape? shape, Unit? unit}) =>
      throw UnimplementedError();
}

/// A gauge with a style of its own.
@Deprecated('Use Gauge.')
abstract class StyledGauge extends Gauge with _$StyledGauge {}

/// Builds a [Gauge] of [T].
typedef GaugeBuilder<T extends Object> = Gauge Function(T value, Unit? unit);
