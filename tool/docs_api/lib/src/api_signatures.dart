import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:docs_api/src/ids.dart';

/// Code as the site shows it: runs of plain text and of linked names, as the
/// `Inline[]` of `api-types.ts`.
typedef Inline = List<Object>;

/// Writes declarations and types as [Inline] code whose names link to what
/// they name.
final class Signatures {
  /// Links names by [ids].
  const Signatures(this.ids);

  /// Where the names link.
  final SymbolIds ids;

  /// [type] as written in a signature.
  Inline type(DartType type) => (_Writer(ids)..type(type)).parts;

  /// The type parameters of a declaration, in angle brackets; null without
  /// any.
  Inline? typeParameters(List<TypeParameterElement> parameters) =>
      parameters.isEmpty
      ? null
      : (_Writer(ids)..typeParameters(parameters)).parts;

  /// The declaration line of [element], broken over lines past 80 columns.
  ///
  /// [defaultOf] gives the source of a parameter's default value, and
  /// [initializer] is what a constant is set to, when it should show.
  Inline declaration(
    Element element, {
    required String? Function(FormalParameterElement) defaultOf,
    String? initializer,
  }) {
    final line = _Writer(ids, defaultOf: defaultOf);
    line.declaration(element, initializer);
    if (line.length <= 80) return line.parts;
    final wrapped = _Writer(ids, defaultOf: defaultOf, wrap: true);
    wrapped.declaration(element, initializer);
    return wrapped.parts;
  }
}

/// The keywords a declaration carries: a class's `sealed` or `final`, a
/// member's `static`, `const`, `late`.
List<String> modifiersOf(Element element) => switch (element) {
  ClassElement() => [
    if (element.isSealed) 'sealed' else if (element.isAbstract) 'abstract',
    if (element.isBase) 'base',
    if (element.isInterface) 'interface',
    if (element.isFinal) 'final',
    if (element.isMixinClass) 'mixin',
  ],
  MixinElement(:final isBase) => [if (isBase) 'base'],
  PropertyInducingElement() => [
    if (element case FieldElement(isStatic: true)) 'static',
    if (element case FieldElement(isAbstract: true)) 'abstract',
    if (element.isLate) 'late',
    if (element.isConst) 'const' else if (element.isFinal) 'final',
  ],
  ExecutableElement(:final enclosingElement) => [
    if (element.isStatic && enclosingElement is InstanceElement) 'static',
    if (element.isAbstract) 'abstract',
  ],
  _ => const [],
};

/// The mixins of [element] a reader sees: a private one is how generated
/// code adds members to a class, which are the class's own.
List<InterfaceType> publicMixins(InterfaceElement element) => [
  for (final mixin in element.mixins)
    if (mixin.element.isPublic) mixin,
];

final class _Writer {
  _Writer(this.ids, {this.defaultOf, this.wrap = false});

  final SymbolIds ids;
  final String? Function(FormalParameterElement)? defaultOf;
  final bool wrap;

  final Inline parts = [];
  int length = 0;

  void text(String text) {
    if (text.isEmpty) return;
    length += text.length;
    if (parts.lastOrNull case final String last) {
      parts.last = '$last$text';
    } else {
      parts.add(text);
    }
  }

  void name(Element element) {
    final name = element.name ?? '';
    switch (ids.linkOf(element)) {
      case (id: final id?, url: _):
        length += name.length;
        parts.add({'text': name, 'ref': id});
      case (id: _, url: final url?):
        length += name.length;
        parts.add({'text': name, 'url': url});
      case _:
        text(name);
    }
  }

  void list<T>(Iterable<T> items, void Function(T) write) {
    var first = true;
    for (final item in items) {
      if (!first) text(', ');
      first = false;
      write(item);
    }
  }

  void type(DartType type) {
    if (type.alias case final alias?) {
      name(alias.element);
      _arguments(alias.typeArguments);
      _nullable(type);
      return;
    }
    switch (type) {
      case InterfaceType(:final element, :final typeArguments):
        name(element);
        _arguments(typeArguments);
      case FunctionType():
        this.type(type.returnType);
        text(' Function');
        typeParameters(type.typeParameters);
        parameters(type.formalParameters, breakable: false);
      case RecordType():
        text('(');
        list(type.positionalFields, (field) => this.type(field.type));
        if (type.namedFields.isNotEmpty) {
          text(type.positionalFields.isEmpty ? '{' : ', {');
          list(type.namedFields, (field) {
            this.type(field.type);
            text(' ${field.name}');
          });
          text('}');
        } else if (type.positionalFields.length == 1) {
          text(',');
        }
        text(')');
      default:
        text(type.getDisplayString());
        return;
    }
    _nullable(type);
  }

  void _arguments(List<DartType> arguments) {
    if (arguments.isEmpty) return;
    text('<');
    list(arguments, type);
    text('>');
  }

  void _nullable(DartType type) {
    if (type.nullabilitySuffix == NullabilitySuffix.question) text('?');
  }

  void typeParameters(List<TypeParameterElement> parameters) {
    if (parameters.isEmpty) return;
    text('<');
    list(parameters, (parameter) {
      text(parameter.name ?? '_');
      if (parameter.bound case final bound?) {
        text(' extends ');
        type(bound);
      }
    });
    text('>');
  }

  void parameters(
    List<FormalParameterElement> parameters, {
    bool breakable = true,
  }) {
    final shown = [
      for (final parameter in parameters)
        if (!parameter.metadata.hasInternal) parameter,
    ];
    final broken = wrap && breakable && shown.isNotEmpty;
    final optional = shown.indexWhere(
      (parameter) => !parameter.isRequiredPositional,
    );
    final named = shown.any((parameter) => parameter.isNamed);
    text('(');
    for (final (index, parameter) in shown.indexed) {
      if (index == optional) text(named ? '{' : '[');
      if (broken) text('\n  ');
      _parameter(parameter);
      if (index + 1 < shown.length) {
        text(broken && index + 1 != optional ? ',' : ', ');
      } else if (broken) {
        text(',\n');
      }
    }
    if (optional >= 0) text(named ? '}' : ']');
    text(')');
  }

  void _parameter(FormalParameterElement parameter) {
    if (parameter.isRequiredNamed) text('required ');
    type(parameter.type);
    if (parameter.name case final name? when name.isNotEmpty) text(' $name');
    if (defaultOf?.call(parameter) case final value?) text(' = $value');
  }

  void declaration(Element element, String? initializer) {
    for (final modifier in modifiersOf(element)) {
      if (modifier != 'abstract' || element is ClassElement) {
        text('$modifier ');
      }
    }
    switch (element) {
      case ExtensionTypeElement():
        text('extension type ${element.name}');
        typeParameters(element.typeParameters);
        text('(');
        type(element.representation.type);
        text(' ${element.representation.name})');
        _clause('implements', element.interfaces);
      case ExtensionElement():
        text('extension ${element.name}');
        typeParameters(element.typeParameters);
        text(' on ');
        type(element.extendedType);
      case InterfaceElement():
        text(switch (element) {
          MixinElement() => 'mixin ',
          EnumElement() => 'enum ',
          _ => 'class ',
        });
        text(element.name!);
        typeParameters(element.typeParameters);
        if (element is ClassElement) {
          if (element.supertype case final type? when !type.isDartCoreObject) {
            _clause('extends', [type]);
          }
        }
        if (element is MixinElement) {
          _clause('on', [
            for (final type in element.superclassConstraints)
              if (!type.isDartCoreObject) type,
          ]);
        }
        _clause('with', publicMixins(element));
        _clause('implements', element.interfaces);
      case TypeAliasElement():
        text('typedef ${element.name}');
        typeParameters(element.typeParameters);
        text(' = ');
        type(element.aliasedType);
      case ConstructorElement():
        if (element.isConst) text('const ');
        if (element.isFactory) text('factory ');
        text(element.enclosingElement.name!);
        if (element.name case final name? when name != 'new') text('.$name');
        parameters(element.formalParameters);
      case GetterElement():
        type(element.returnType);
        text(' get ${element.name}');
      case SetterElement():
        text('set ${element.name}');
        parameters(element.formalParameters);
      case ExecutableElement():
        type(element.returnType);
        text(' ');
        if (element is MethodElement && element.isOperator) text('operator ');
        text(element.name!);
        typeParameters(element.typeParameters);
        parameters(element.formalParameters);
      case VariableElement():
        type(element.type);
        text(' ${element.name}');
        if (initializer != null) text(' = $initializer');
      default:
        throw StateError('No declaration for ${element.kind}: $element');
    }
  }

  void _clause(String keyword, List<DartType> types) {
    if (types.isEmpty) return;
    text('${wrap ? '\n    ' : ' '}$keyword ');
    list(types, type);
  }
}
