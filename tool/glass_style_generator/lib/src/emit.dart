import 'package:glass_style_generator/src/model.dart';

/// The code of [classes], as the part file of their library holds it.
String emit(Iterable<StyleClass> classes) => [
  for (final style in classes)
    switch (style) {
      GlassStyleClass() => _glassStyle(style),
      NestedStyleClass() => _nestedStyle(style),
    },
].join('\n');

String _glassStyle(GlassStyleClass style) {
  final name = style.name;
  final fields = style.fields;
  return '''
mixin _\$$name on GlassStyle<$name> {
  $name get _self => this as $name;

  @override
  $name merge($name? other) {
    final self = _self;
    if (other == null) return self;
    return $name(${_merged(fields)});
  }
${_copyWith(name, fields)}
  @override
  $name lerp($name? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return $name(${_lerped(fields, 'self', 'other')});
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is $name && ${_equal(fields)};
  }

  @override
  int get hashCode {
    final self = _self;
    return ${_hash(fields)};
  }
${_diagnostics(fields)}}
''';
}

String _nestedStyle(NestedStyleClass style) {
  final name = style.name;
  final fields = style.fields;
  return '''
mixin _\$$name on Diagnosticable {
  $name get _self => this as $name;

  /// This style over [other]: a field this style leaves null comes from
  /// [other].
  $name merge($name? other) {
    final self = _self;
    if (other == null) return self;
    return $name(${_merged(fields)});
  }
${_copyWith(name, fields)}
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is $name && ${_equal(fields)};
  }

  @override
  int get hashCode {
    final self = _self;
    return ${_hash(fields)};
  }
${_diagnostics(fields)}}

$name? _\$lerp$name($name? a, $name? b, double t) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return $name(${_lerped(fields, 'a', 'b')});
}
''';
}

String _copyWith(String type, List<StyleField> fields) =>
    '''

  /// A copy of this style with the given fields replaced.
  $type copyWith({${fields.map((f) => '${f.type} ${f.name},').join()}}) {
    final self = _self;
    return $type(${fields.map((f) => '${f.name}: ${f.name} ?? self.${f.name},').join()});
  }
''';

String _merged(List<StyleField> fields) => fields
    .map(
      (f) => '${f.name}: ${f.rule.merge('self.${f.name}', 'other.${f.name}')},',
    )
    .join();

String _lerped(List<StyleField> fields, String a, String b) => fields
    .map((f) => '${f.name}: ${f.rule.lerp('$a.${f.name}', '$b.${f.name}')},')
    .join();

String _equal(List<StyleField> fields) =>
    fields.map((f) => 'other.${f.name} == self.${f.name}').join(' && ');

/// `Object.hash` takes two to twenty values.
String _hash(List<StyleField> fields) {
  final values = [for (final f in fields) 'self.${f.name}'];
  return switch (values.length) {
    1 => '${values.single}.hashCode',
    <= 20 => 'Object.hash(${values.join(', ')})',
    _ => 'Object.hashAll([${values.join(', ')}])',
  };
}

String _diagnostics(List<StyleField> fields) =>
    '''

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
${fields.map((f) => '    properties.add(${f.property('self')});\n').join()}  }
''';
