/// Writes public declarations the way their source does, short enough to read
/// at a glance: each member with the first sentence of its doc.
library;

import 'package:apple_liquid_glass/src/docs/api.dart';
import 'package:apple_liquid_glass/src/docs/dart_source.dart';

/// The declaration of [found] with its members, as Dart.
String outlineOf(PublicName found, PublicApi api) {
  final declaration = found.declaration;
  if (declaration.kind == .function) {
    return _callable(declaration, found, api, told: {});
  }
  if (declaration.kind != .type) return '${_joined(declaration)};';
  final members = api.membersOf(found);
  final told = <String>{};
  final lines = <String>[];
  for (final value in members.where((member) => member.kind == .value)) {
    lines.addAll([..._briefly(value.doc), '${value.name},']);
  }
  final constructors = [
    for (final member in members)
      if (member.kind == .constructor) member,
  ];
  for (final constructor in constructors) {
    lines
      ..addAll(_briefly(constructor.doc))
      ..add(_callable(constructor, found, api, told: told));
  }
  final passed = {
    for (final constructor in constructors)
      for (final parameter in constructor.parameters!) parameter.name,
  };
  for (final member in members) {
    final isShown =
        member.kind == .constructor ||
        member.kind == .value ||
        member.kind == .field && passed.contains(member.name) ||
        _isPlumbing(member.name);
    if (isShown) continue;
    lines.addAll([
      ..._briefly(member.doc),
      if (member.kind == .function)
        '${_oneLine(member, found, api)};'
      else
        '${member.head};',
    ]);
  }
  final body = lines
      .expand((line) => line.split('\n'))
      .map((line) => '  $line')
      .join('\n');
  final head = _joined(declaration);
  return body.isEmpty ? '$head {}' : '$head {\n$body\n}';
}

/// The signatures of an [outline] alone.
String withoutDocs(String outline) => outline
    .split('\n')
    .where((line) => !line.trimLeft().startsWith('///'))
    .join('\n');

/// The declaration of the [member] of [type] by itself, as Dart.
String memberOutline(Declaration member, PublicName type, PublicApi api) =>
    switch (member.kind) {
      .constructor || .function => _callable(member, type, api, told: {}),
      .value => '${type.name}.${member.name}',
      _ => '${_joined(member)};',
    };

/// The doc of [declaration] without where its numbers come from, which only
/// the library's own developers need.
String guidanceOf(Declaration declaration) => declaration.doc
    .split('\n\n')
    .where((part) => !_origin.hasMatch(part))
    .join('\n\n')
    .replaceAll(_citation, '')
    .replaceAll('NEAR:', 'Approximate:');

final _origin = RegExp(r'^(?:Fidelity|Measured|NEAR)\b');
final _citation = RegExp(r'\s*\([^()]*\bpassports?\b[^()]*\)');

/// The first sentence of [doc] on one line.
String firstSentenceOf(String doc) {
  final summary = summaryOf(doc);
  final end = RegExp(r'(?<!e\.g|i\.e|vs)\.\s+(?=[A-Z`\[])').firstMatch(summary);
  return end == null ? summary : summary.substring(0, end.start + 1);
}

/// What every style and value class has, which the outline leaves to its
/// reader.
bool _isPlumbing(String name) => const {
  'merge',
  'lerp',
  'debugFillProperties',
  'hashCode',
  'operator ==',
  'toString',
  'createRenderObject',
  'updateRenderObject',
}.contains(name);

String _joined(Declaration declaration) => [
  declaration.head,
  declaration.tail,
].where((part) => part.isNotEmpty).join(' ');

Iterable<String> _briefly(String doc) sync* {
  final sentence = firstSentenceOf(doc);
  if (sentence.isNotEmpty) yield '/// $sentence';
}

/// [declaration] with a line for each parameter and its doc, unless [told]
/// has it already.
String _callable(
  Declaration declaration,
  PublicName owner,
  PublicApi api, {
  required Set<String> told,
}) {
  final parameters = [
    for (final parameter in declaration.parameters!)
      if (parameter.name != 'key') parameter,
  ];
  final tail = declaration.tail.isEmpty ? ';' : ' ${declaration.tail};';
  if (parameters.isEmpty) return '${declaration.head}()$tail';
  var hasDocs = false;
  List<String> write(Parameter parameter) {
    final field = api.fieldOf(owner.declaration, parameter.name, owner.file);
    final doc = parameter.doc.isNotEmpty ? parameter.doc : field?.doc ?? '';
    final text = _parameter(parameter, field);
    final isNew = doc.isNotEmpty && told.add('$text $doc');
    hasDocs |= isNew;
    return [if (isNew) ..._briefly(doc), '$text,'];
  }

  final lines = <String>[];
  var open = '(';
  var close = ')';
  for (final parameter in parameters) {
    final bracket = parameter.isNamed
        ? '{}'
        : parameter.isRequired
        ? ''
        : '[]';
    if (bracket.isNotEmpty && close == ')') {
      close = '${bracket[1]})';
      if (lines.isEmpty) {
        open = '(${bracket[0]}';
      } else {
        lines.last = '${lines.last} ${bracket[0]}';
      }
    }
    lines.addAll(write(parameter));
  }
  final short = _arguments(parameters, owner, api);
  if (!hasDocs && declaration.head.length + short.length < 76) {
    return '${declaration.head}$short$tail';
  }
  return [
    '${declaration.head}$open',
    for (final line in lines) '  $line',
    '$close$tail',
  ].join('\n');
}

String _oneLine(Declaration declaration, PublicName owner, PublicApi api) => [
  declaration.head + _arguments(declaration.parameters ?? const [], owner, api),
  declaration.tail,
].where((part) => part.isNotEmpty).join(' ');

String _arguments(
  List<Parameter> parameters,
  PublicName owner,
  PublicApi api,
) {
  String write(Parameter parameter) => _parameter(
    parameter,
    api.fieldOf(owner.declaration, parameter.name, owner.file),
  );
  final required = [
    for (final one in parameters)
      if (!one.isNamed && one.isRequired) write(one),
  ];
  final optional = [
    for (final one in parameters)
      if (!one.isNamed && !one.isRequired) write(one),
  ];
  final named = [
    for (final one in parameters)
      if (one.isNamed) write(one),
  ];
  return '(${[
    ...required,
    if (optional.isNotEmpty) '[${optional.join(', ')}]',
    if (named.isNotEmpty) '{${named.join(', ')}}',
  ].join(', ')})';
}

String _parameter(Parameter parameter, Declaration? field) {
  final type = parameter.type ?? _typeOf(field);
  return [
    if (parameter.isNamed && parameter.isRequired) 'required',
    if (type != null)
      '$type ${parameter.name}'
    else
      '${parameter.isSuper ? 'super.' : ''}${parameter.name}',
    if (parameter.defaultValue case final value?) '= $value',
  ].join(' ');
}

/// The type a field's or a getter's [declaration] gives it.
String? _typeOf(Declaration? declaration) {
  if (declaration == null) return null;
  final text = declaration.head
      .replaceFirst(
        RegExp('^(?:(?:external|abstract|covariant|late|static|final|var) )+'),
        '',
      )
      .replaceFirst(RegExp(r'\bget '), '');
  final end = text.lastIndexOf(' ');
  return end < 0 ? null : text.substring(0, end);
}
