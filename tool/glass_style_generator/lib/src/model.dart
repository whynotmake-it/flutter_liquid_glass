/// A class the generator writes members for.
sealed class StyleClass {
  /// A class named [name] with [fields].
  const StyleClass(this.name, this.fields);

  /// The class's name.
  final String name;

  /// The fields its members carry, in declaration order.
  final List<StyleField> fields;
}

/// A `GlassStyle`: an instance `merge`, `copyWith` and `lerp`.
final class GlassStyleClass extends StyleClass {
  /// A style named [name] with [fields].
  const GlassStyleClass(super.name, super.fields);
}

/// A style nested in other styles: an instance `merge` and a static `lerp`
/// between two nullable values, as Flutter's `ButtonStyle.lerp` is.
final class NestedStyleClass extends StyleClass {
  /// A nested style named [name] with [fields].
  const NestedStyleClass(super.name, super.fields);
}

/// A field of a style.
final class StyleField {
  /// A field [name] of [type], following [rule].
  const StyleField(this.name, this.type, this.rule);

  /// The field's name.
  final String name;

  /// Its declared type as written, nullable.
  final String type;

  /// How its values merge, lerp and show.
  final ValueRule rule;

  /// The diagnostics property describing it in [self].
  String property(String self) {
    final valueType = type.endsWith('?')
        ? type.substring(0, type.length - 1)
        : type;
    return rule.property(name, '$self.$name', valueType);
  }
}

/// How the values of a field's type merge, lerp and show in a style.
///
/// The rules call the helpers of `GlassStyle` and the types' own lerps, so
/// what a rule means stays in the library the styles live in.
sealed class ValueRule {
  /// A rule.
  const ValueRule();

  /// [a], this style's value, over [b], the other's: [a] unless it is null.
  String merge(String a, String b) => '$a ?? $b';

  /// A `(T over, T under) => T` merging two values a state resolves on
  /// both sides, or null where the first one set wins.
  String? get stateMerge => null;

  /// The value between [a] and [b] at `t`.
  String lerp(String a, String b) => '$lerpFunction($a, $b, t)';

  /// A `(T? a, T? b, double t) => T?` lerping the values, as a state
  /// property of them lerps them state by state.
  String get lerpFunction;

  /// The diagnostics property describing [value], of [type], under [name].
  String property(String name, String value, String type) =>
      "DiagnosticsProperty<$type>('$name', $value, defaultValue: null)";
}

/// A `Color`: it lerps as a dynamic color, resolving each variant of its
/// own, and a null end jumps at the middle.
final class ColorRule extends ValueRule {
  /// The rule of a `Color`.
  const ColorRule();

  @override
  String get lerpFunction => 'GlassDynamicColor.lerp';
}

/// A `TextStyle`: the other's style merges under this one's, attribute by
/// attribute.
final class TextStyleRule extends ValueRule {
  /// The rule of a `TextStyle`.
  const TextStyleRule();

  @override
  String merge(String a, String b) => '$b?.merge($a) ?? $a';

  @override
  String get stateMerge => 'GlassStyle.mergeTextStyles';

  @override
  String get lerpFunction => 'GlassStyle.lerpNullable(TextStyle.lerp)';
}

/// A `double`.
final class DoubleRule extends ValueRule {
  /// The rule of a `double`.
  const DoubleRule();

  @override
  String get lerpFunction => 'GlassStyle.lerpNullable(lerpDouble)';

  @override
  String property(String name, String value, String type) =>
      "DoubleProperty('$name', $value, defaultValue: null)";
}

/// A type with a static `lerp(T? a, T? b, double t)`, such as `Size` or
/// `EdgeInsetsGeometry`; a null end jumps at the middle rather than grow
/// from the zero the type's own lerp takes for it.
final class StaticLerpRule extends ValueRule {
  /// The rule of [typeName].
  const StaticLerpRule(this.typeName);

  /// The type as code names it, without type arguments.
  final String typeName;

  @override
  String get lerpFunction => 'GlassStyle.lerpNullable($typeName.lerp)';
}

/// A `ShapeBorder`: it lerps when the two shapes lerp into one of its
/// type, and jumps at the middle otherwise.
final class ShapeRule extends ValueRule {
  /// The rule of a `ShapeBorder`.
  const ShapeRule();

  @override
  String get lerpFunction => 'GlassStyle.lerpShape';
}

/// A [NestedStyleClass]: this style's value merges over the other's, and
/// the type's own lerp lerps it.
final class NestedStyleRule extends ValueRule {
  /// The rule of the nested style [typeName].
  const NestedStyleRule(this.typeName);

  /// The type as code names it.
  final String typeName;

  @override
  String merge(String a, String b) => '$a?.merge($b) ?? $b';

  @override
  String get lerpFunction => '$typeName.lerp';
}

/// Another `GlassStyle`: this style's value merges over the other's, and
/// the two lerp by the style's own `lerp`, a null end jumping at the middle.
final class GlassStyleRule extends ValueRule {
  /// The rule of a style held by a style.
  const GlassStyleRule();

  @override
  String merge(String a, String b) => '$a?.merge($b) ?? $b';

  @override
  String get lerpFunction => 'GlassStyle.lerpStyle';
}

/// A `WidgetStateProperty`: the other's property fills the states this one
/// leaves null, a state both resolve merges by the rule of the values, and
/// each state lerps by it.
final class StatesRule extends ValueRule {
  /// The rule of a property resolving to [valueType] by [values].
  const StatesRule(this.values, this.valueType);

  /// The rule of the values the property resolves to.
  final ValueRule values;

  /// Their type as written, nullable.
  final String valueType;

  @override
  String merge(String a, String b) => switch (values.stateMerge) {
    final merge? => 'GlassStyle.mergeStates($a, $b, merge: $merge)',
    null => 'GlassStyle.mergeStates($a, $b)',
  };

  @override
  String lerp(String a, String b) =>
      'WidgetStateProperty.lerp<$valueType>($a, $b, t, ${values.lerpFunction})';

  @override
  String get lerpFunction => '(a, b, t) => ${lerp('a', 'b')}';
}

/// A value that does not lerp, such as a builder or an enum: it jumps at
/// the middle.
final class SnapRule extends ValueRule {
  /// The rule of a value that does not lerp; a function shows by whether
  /// it is set.
  const SnapRule({this.isFunction = false});

  /// Whether the value is a function, such as a builder.
  final bool isFunction;

  @override
  String lerp(String a, String b) => 't < 0.5 ? $a : $b';

  @override
  String get lerpFunction => '(a, b, t) => t < 0.5 ? a : b';

  @override
  String property(String name, String value, String type) => isFunction
      ? "ObjectFlagProperty<$type>.has('$name', $value)"
      : super.property(name, value, type);
}
