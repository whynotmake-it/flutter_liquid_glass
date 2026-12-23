import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:glass_style_generator/src/emit.dart';
import 'package:glass_style_generator/src/model.dart';
import 'package:test/test.dart';

String _flat(String code) => code.replaceAll(RegExp(r'\s+'), ' ');

List<StyleField> _fields(int count) => [
  for (var i = 0; i < count; i++)
    StyleField('f$i', 'Color?', const ColorRule()),
];

void main() {
  group('a field merges and lerps by the rule of its type', () {
    for (final (name, rule, merge, lerp) in [
      (
        'a color',
        const ColorRule(),
        'a ?? b',
        'GlassDynamicColor.lerp(a, b, t)',
      ),
      (
        'a text style',
        const TextStyleRule(),
        'b?.merge(a) ?? a',
        'GlassStyle.lerpNullable(TextStyle.lerp)(a, b, t)',
      ),
      (
        'a double',
        const DoubleRule(),
        'a ?? b',
        'GlassStyle.lerpNullable(lerpDouble)(a, b, t)',
      ),
      (
        'a type with a static lerp',
        const StaticLerpRule('ui.Size'),
        'a ?? b',
        'GlassStyle.lerpNullable(ui.Size.lerp)(a, b, t)',
      ),
      ('a shape', const ShapeRule(), 'a ?? b', 'GlassStyle.lerpShape(a, b, t)'),
      (
        'a nested style',
        const NestedStyleRule('GlassBarItemStyle'),
        'a?.merge(b) ?? b',
        'GlassBarItemStyle.lerp(a, b, t)',
      ),
      (
        'another style',
        const GlassStyleRule(),
        'a?.merge(b) ?? b',
        'GlassStyle.lerpStyle(a, b, t)',
      ),
      (
        'a state property of colors',
        const StatesRule(ColorRule(), 'Color?'),
        'GlassStyle.mergeStates(a, b)',
        'WidgetStateProperty.lerp<Color?>(a, b, t, GlassDynamicColor.lerp)',
      ),
      (
        'a state property of text styles, merged in a state both set',
        const StatesRule(TextStyleRule(), 'TextStyle?'),
        'GlassStyle.mergeStates(a, b, merge: GlassStyle.mergeTextStyles)',
        'WidgetStateProperty.lerp<TextStyle?>(a, b, t, '
            'GlassStyle.lerpNullable(TextStyle.lerp))',
      ),
      ('anything else', const SnapRule(), 'a ?? b', 't < 0.5 ? a : b'),
    ]) {
      test(name, () {
        expect(rule.merge('a', 'b'), merge);
        expect(rule.lerp('a', 'b'), lerp);
      });
    }

    test('a state property of values that do not lerp jumps state by '
        'state', () {
      expect(
        const StatesRule(SnapRule(), 'MouseCursor?').lerp('a', 'b'),
        'WidgetStateProperty.lerp<MouseCursor?>(a, b, t, '
        '(a, b, t) => t < 0.5 ? a : b)',
      );
    });
  });

  test('a style is a mixin of its members over GlassStyle', () {
    final code = emit([
      const GlassStyleClass('FooStyle', [
        StyleField(
          'color',
          'WidgetStateProperty<Color?>?',
          StatesRule(ColorRule(), 'Color?'),
        ),
        StyleField('builder', 'FooBuilder?', SnapRule()),
      ]),
    ]);
    parseString(content: code);
    final flat = _flat(code);
    expect(flat, contains(r'mixin _$FooStyle on GlassStyle<FooStyle>'));
    expect(
      flat,
      contains(
        'return FooStyle(color: GlassStyle.mergeStates(self.color, '
        'other.color),builder: self.builder ?? other.builder,);',
      ),
    );
    expect(
      flat,
      contains('builder: t < 0.5 ? self.builder : other.builder,'),
    );
    expect(
      flat,
      contains(
        'other is FooStyle && '
        'other.color == self.color && other.builder == self.builder',
      ),
    );
    expect(flat, contains('Object.hash(self.color, self.builder)'));
  });

  test('a hash takes one value as is and more than twenty as a list', () {
    expect(
      _flat(emit([GlassStyleClass('A', _fields(1))])),
      contains('return self.f0.hashCode;'),
    );
    expect(
      _flat(emit([GlassStyleClass('A', _fields(20))])),
      contains('return Object.hash(self.f0,'),
    );
    expect(
      _flat(emit([GlassStyleClass('A', _fields(21))])),
      contains('return Object.hashAll([self.f0,'),
    );
  });

  test('a nested style merges as a member and lerps through a function its '
      'static lerp calls', () {
    final code = emit([NestedStyleClass('BarStyle', _fields(2))]);
    parseString(content: code);
    final flat = _flat(code);
    expect(flat, contains(r'mixin _$BarStyle on Diagnosticable {'));
    expect(flat, contains('BarStyle merge(BarStyle? other)'));
    expect(
      flat,
      contains(
        r'BarStyle? _$lerpBarStyle(BarStyle? a, BarStyle? b, double t) '
        '{ if (a == b) return a; '
        'if (a == null || b == null) return t < 0.5 ? a : b;',
      ),
    );
    expect(flat, isNot(contains('other.type')));
  });

  test('a field shows in diagnostics by its type, a builder by whether it '
      'is set', () {
    expect(
      const StyleField('size', 'double?', DoubleRule()).property('self'),
      "DoubleProperty('size', self.size, defaultValue: null)",
    );
    expect(
      const StyleField(
        'builder',
        'FooBuilder?',
        SnapRule(isFunction: true),
      ).property('self'),
      "ObjectFlagProperty<FooBuilder>.has('builder', self.builder)",
    );
    expect(
      const StyleField(
        'color',
        'WidgetStateProperty<Color?>?',
        StatesRule(ColorRule(), 'Color?'),
      ).property('self'),
      "DiagnosticsProperty<WidgetStateProperty<Color?>>('color', self.color, "
      'defaultValue: null)',
    );
    final flat = _flat(emit([GlassStyleClass('A', _fields(2))]));
    expect(
      flat,
      contains(
        'void debugFillProperties(DiagnosticPropertiesBuilder properties) '
        '{ super.debugFillProperties(properties); final self = _self; '
        "properties.add(DiagnosticsProperty<Color>('f0', self.f0, "
        'defaultValue: null));',
      ),
    );
  });

  test('a copy replaces the fields given', () {
    final flat = _flat(emit([GlassStyleClass('FooStyle', _fields(2))]));
    expect(
      flat,
      contains(
        'FooStyle copyWith({Color? f0,Color? f1,}) { final self = _self; '
        'return FooStyle(f0: f0 ?? self.f0,f1: f1 ?? self.f1,); }',
      ),
    );
    expect(
      _flat(emit([NestedStyleClass('BarStyle', _fields(1))])),
      contains(
        'BarStyle copyWith({Color? f0,}) { final self = _self; '
        'return BarStyle(f0: f0 ?? self.f0,); }',
      ),
    );
  });
}
