import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:glass_style_generator/src/emit.dart';
import 'package:glass_style_generator/src/model.dart';

/// The members of each class of [library] that mixes in `_$` and its own
/// name, such as `class GlassSwitchStyle extends GlassStyle<GlassSwitchStyle>
/// with _$GlassSwitchStyle`, or null when it has none.
Future<String?> generateStyles(
  LibraryElement library,
  Resolver resolver,
) async {
  final reader = _Reader(resolver, library.uri.pathSegments.first);
  final requested = <ClassElement, ClassDeclaration>{};
  for (final element in library.classes) {
    if (await reader.requested(element) case final node?) {
      requested[element] = node;
    }
  }
  if (requested.isEmpty) return null;
  return emit([
    for (final MapEntry(key: element, value: node) in requested.entries)
      await reader.read(element, node, requested),
  ]);
}

/// A class the generator cannot write members for, and why.
final class StyleError implements Exception {
  /// The [message] about [element].
  StyleError(this.message, {required this.element});

  /// What is wrong, and what to write instead.
  final String message;

  /// The class or field it is about.
  final Element element;

  @override
  String toString() {
    final fragment = element.firstFragment;
    final unit = fragment.libraryFragment;
    if (unit == null) return '${element.library?.uri}: $message';
    final line = unit.lineInfo
        .getLocation(fragment.nameOffset ?? fragment.offset)
        .lineNumber;
    return '${unit.source.uri}:$line: $message';
  }
}

class _Reader {
  _Reader(this._resolver, this._package);

  final Resolver _resolver;

  /// The package of the library being written; only its classes can be
  /// nested styles.
  final String _package;

  Future<ClassDeclaration?> requested(ClassElement element) async {
    final node = await _resolver.astNodeFor(element.firstFragment);
    if (node is! ClassDeclaration) return null;
    final mixins = node.withClause?.mixinTypes ?? const <NamedType>[];
    final own = '_\$${element.name}';
    return mixins.any((m) => m.importPrefix == null && m.name.lexeme == own)
        ? node
        : null;
  }

  Future<StyleClass> read(
    ClassElement element,
    ClassDeclaration node,
    Map<ClassElement, ClassDeclaration> requested,
  ) async {
    final name = element.name!;
    if (element.supertype?.element case final ClassElement base
        when requested.containsKey(base)) {
      throw StyleError(
        '$name extends ${base.name}, a style the generator writes. A theme '
        'keeps one style per widget class: ${base.name} is the style of '
        'every kind of its widget, and each kind keeps its own defaults.',
        element: element,
      );
    }
    final fields = await _fields(element, node);
    _checkConstructor(element, fields);
    if (_isGlassStyle(element)) {
      return GlassStyleClass(name, fields);
    }
    final lerp = element.getMethod('lerp');
    if (lerp == null || !lerp.isStatic) {
      throw StyleError(
        '$name is a nested style, which lerps between two nullable styles. '
        'Declare it:\n'
        '  static $name? lerp($name? a, $name? b, double t) =>\n'
        '      _\$lerp$name(a, b, t);',
        element: element,
      );
    }
    return NestedStyleClass(name, fields);
  }

  // The instance fields [node] declares, in order: the declaring parameters
  // of its primary constructor, then the fields of its body.
  Iterable<_Declared> _declaredFields(ClassDeclaration node) sync* {
    if (node.namePart case PrimaryConstructorDeclaration(
      :final formalParameters,
    )) {
      for (final parameter in formalParameters.parameters) {
        if (parameter
            case RegularFormalParameter(
              constFinalOrVarKeyword: Token(:final keyword),
              :final name?,
            )
            when keyword == Keyword.FINAL || keyword == Keyword.VAR) {
          yield (
            name: name.lexeme,
            type: parameter.type,
            isFinal: keyword == Keyword.FINAL,
            source: parameter.toSource(),
          );
        }
      }
    }
    for (final declaration in node.body.members.whereType<FieldDeclaration>()) {
      if (declaration.staticKeyword != null) continue;
      final list = declaration.fields;
      for (final variable in list.variables) {
        yield (
          name: variable.name.lexeme,
          type: list.type,
          isFinal: list.isFinal,
          source: list.toSource(),
        );
      }
    }
  }

  Future<List<StyleField>> _fields(
    ClassElement element,
    ClassDeclaration node,
  ) async {
    final fields = <StyleField>[];
    for (final (:name, :type, :isFinal, :source) in _declaredFields(node)) {
      if (!isFinal || type == null) {
        throw StyleError(
          'The fields of ${element.name} are final and typed: $source',
          element: element,
        );
      }
      if (name.startsWith('_')) {
        throw StyleError(
          '${element.name}.$name is private; a style carries public '
          'fields, each a named parameter of its constructor.',
          element: element,
        );
      }
      final field = element.getField(name)!;
      fields.add(
        StyleField(name, type.toSource(), await _rule(field.type, type)),
      );
    }
    if (fields.isEmpty) {
      throw StyleError(
        '${element.name} has no fields to merge or lerp.',
        element: element,
      );
    }
    return fields;
  }

  void _checkConstructor(ClassElement element, List<StyleField> fields) {
    final parameters = element.unnamedConstructor?.formalParameters;
    final named = {
      for (final p in parameters ?? const <FormalParameterElement>[])
        if (p.isNamed) p.name,
    };
    final missing = [
      for (final f in fields)
        if (!named.contains(f.name)) f.name,
    ];
    if (parameters == null ||
        missing.isNotEmpty ||
        parameters.any((p) => p.isPositional)) {
      throw StyleError(
        '${element.name}() takes each field as a named parameter and '
        'nothing else${missing.isEmpty ? '' : '; it misses $missing'}.',
        element: element,
      );
    }
  }

  Future<ValueRule> _rule(DartType type, TypeAnnotation? annotation) async {
    if (type is! InterfaceType) {
      return SnapRule(isFunction: type is FunctionType);
    }
    final element = type.element;
    if (_isFlutter(element, 'WidgetStateProperty')) {
      final argument = annotation is NamedType
          ? annotation.typeArguments?.arguments.single
          : null;
      final values = type.typeArguments.single;
      return StatesRule(
        await _rule(values, argument),
        argument?.toSource() ?? values.getDisplayString(),
      );
    }
    if (element.name == 'Color' &&
        element.library.uri.toString() == 'dart:ui') {
      return const ColorRule();
    }
    if (_isFlutter(element, 'TextStyle')) return const TextStyleRule();
    if (type.isDartCoreDouble) return const DoubleRule();
    final name = annotation is NamedType
        ? [
            ?annotation.importPrefix?.name.lexeme,
            annotation.name.lexeme,
          ].join('.')
        : element.name!;
    if (element is ClassElement && _inPackage(element, _package)) {
      if (_isGlassStyle(element)) return const GlassStyleRule();
      if (await requested(element) != null) return NestedStyleRule(name);
    }
    if ([type, ...type.allSupertypes].any(
      (t) => _isFlutter(t.element, 'ShapeBorder'),
    )) {
      return const ShapeRule();
    }
    final lerp = element.getMethod('lerp');
    if (lerp != null && lerp.isStatic) return StaticLerpRule(name);
    return const SnapRule();
  }
}

// A field a class declares, in its body or as a declaring parameter.
typedef _Declared = ({
  String name,
  TypeAnnotation? type,
  bool isFinal,
  String source,
});

bool _inPackage(Element element, String package) {
  final uri = element.library?.uri;
  return uri != null &&
      uri.isScheme('package') &&
      uri.pathSegments.first == package;
}

bool _isFlutter(Element element, String name) =>
    element.name == name && _inPackage(element, 'flutter');

bool _isGlassStyle(ClassElement element) => element.allSupertypes.any(
  (t) =>
      t.element.name == 'GlassStyle' &&
      _inPackage(t.element, 'apple_liquid_glass'),
);
