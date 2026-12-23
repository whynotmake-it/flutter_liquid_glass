import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/src/dart/ast/extensions.dart';
import 'package:docs_api/src/ids.dart';
import 'package:docs_api/src/samples_views.dart';
import 'package:path/path.dart' as p;

/// Where an identifier of a sample leads.
final class SampleLink {
  /// A link from the characters between [start] and [end].
  const SampleLink(this.start, this.end, this.target, [this.hover]);

  /// The link [toJson] wrote.
  factory SampleLink.fromJson(List<Object?> json) => SampleLink(
    json[0]! as int,
    json[1]! as int,
    json[2]! as String,
    json.length > 3 ? json[3] as String? : null,
  );

  /// The first character.
  final int start;

  /// The character after the last.
  final int end;

  /// An id of the site's API, an https address, or `repo:` before a file of
  /// the repository and its line, for a name of another file of the sample's
  /// package; empty for a name of the sample's own, which has only a [hover].
  final String target;

  /// The type or signature of a name the sample declares.
  final String? hover;

  /// This link in a text that starts [offset] characters earlier.
  SampleLink movedBy(int offset) =>
      SampleLink(start + offset, end + offset, target, hover);

  /// The link as the site reads it.
  List<Object?> toJson() => [start, end, target, ?hover];
}

/// What a public symbol is to a reader who looks for what a demo uses, most
/// telling first.
enum SymbolKind {
  /// A widget.
  widget,

  /// A top-level function.
  function,

  /// A style.
  style,

  /// An enum.
  enumeration,

  /// Any other type or variable.
  other,
}

typedef _Use = ({int offset, String id, SymbolKind kind});

/// The links of one resolved unit, and the symbols of the documented packages
/// it names.
final class UnitLinks {
  UnitLinks._(this.links, this._uses);

  /// Reads [unit], resolved in the session [ids] were loaded with. A name of
  /// another file of its package leads there where the file is in [repo].
  factory UnitLinks.of(CompilationUnit unit, SymbolIds ids, {String? repo}) {
    final visitor = _LinkVisitor(ids, unit.declaredFragment!.element, repo);
    unit.accept(visitor);
    final links = visitor.links.values.toList();
    links.sort((a, b) => a.start - b.start);
    return UnitLinks._(links, visitor.uses);
  }

  /// The links by offset.
  final List<SampleLink> links;

  final List<_Use> _uses;

  /// The ids the unit names outside [without]: those whose name holds
  /// [subject] first, then by kind, then the ones named most often.
  List<String> uses({
    String subject = '',
    List<SourceSpan> without = const [],
  }) {
    final counts = <String, int>{};
    final kinds = <String, SymbolKind>{};
    for (final (:offset, :id, :kind) in _uses) {
      if (without.any((span) => offset >= span.start && offset < span.end)) {
        continue;
      }
      counts[id] = (counts[id] ?? 0) + 1;
      kinds[id] = kind;
    }
    final word = subject.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
    int rank(String id) =>
        word.isNotEmpty && id.split('/').last.toLowerCase().contains(word)
        ? 0
        : 1;
    final ids = counts.keys.toList();
    final first = {for (final (index, id) in ids.indexed) id: index};
    ids.sort((a, b) {
      for (final order in [
        rank(a) - rank(b),
        kinds[a]!.index - kinds[b]!.index,
        counts[b]! - counts[a]!,
      ]) {
        if (order != 0) return order;
      }
      return first[a]! - first[b]!;
    });
    return ids;
  }
}

const _longestHover = 100;

final _linkOf = Expando<ElementLink>();

final class _LinkVisitor extends RecursiveAstVisitor<void> {
  _LinkVisitor(this.ids, this.library, this.repo);

  final SymbolIds ids;
  final LibraryElement library;
  final String? repo;
  final links = <int, SampleLink>{};
  final uses = <_Use>[];

  bool _link(Token token, Element? element) {
    if (element == null || token.length == 0) return false;
    final (:id, :url) = _linkOf[element] ??= ids.linkOf(element);
    final target = id ?? url ?? _neighbor(element.baseElement);
    if (target == null) return false;
    links[token.offset] = SampleLink(token.offset, token.end, target);
    _use(token, element.baseElement);
    return true;
  }

  String? _neighbor(Element element) {
    final other = element.library;
    if (repo == null || other == null || other == library) return null;
    if (_packageOf(other) == null || _packageOf(other) != _packageOf(library)) {
      return null;
    }
    final declared = switch (element) {
      PropertyAccessorElement(isOriginVariable: true, :final variable) =>
        variable,
      ConstructorElement(:final enclosingElement) => enclosingElement,
      _ => element,
    };
    final fragment = declared.firstFragment;
    final (offset, file) = (fragment.nameOffset, fragment.libraryFragment);
    if (offset == null || file == null) return null;
    final line = file.lineInfo.getLocation(offset).lineNumber;
    final path = p.posix.joinAll(
      p.split(p.relative(file.source.fullName, from: repo)),
    );
    return 'repo:$path#L$line';
  }

  static String? _packageOf(LibraryElement library) => switch (library.uri) {
    Uri(scheme: 'package', :final pathSegments) => pathSegments.first,
    _ => null,
  };

  void _use(Token token, Element element) {
    final symbol = switch (element) {
      ConstructorElement() ||
      PropertyAccessorElement(isStatic: true) ||
      MethodElement(isStatic: true) => switch (element.enclosingElement) {
        final InstanceElement type => type,
        _ => element,
      },
      _ => element,
    };
    final id = ids.idOf(symbol);
    if (id == null || id.contains('#')) return;
    uses.add((offset: token.offset, id: id, kind: _kindOf(symbol)));
  }

  static SymbolKind _kindOf(Element symbol) => switch (symbol) {
    ClassElement(:final allSupertypes)
        when allSupertypes.any((type) => type.element.name == 'Widget') =>
      SymbolKind.widget,
    TopLevelFunctionElement() => SymbolKind.function,
    EnumElement() => SymbolKind.enumeration,
    InterfaceElement(:final name?) when name.endsWith('Style') =>
      SymbolKind.style,
    _ => SymbolKind.other,
  };

  void _hover(Token token, Element? element) {
    if (element == null || element.library != library) return;
    if (token.lexeme.replaceAll('_', '').isEmpty) return;
    final hover = switch (element.baseElement) {
      PropertyAccessorElement(:final variable) => _typed(variable),
      final VariableElement variable => _typed(variable),
      ConstructorElement() => null,
      final ExecutableElement executable => executable.displayString(),
      _ => null,
    };
    if (hover == null || hover.length > _longestHover) return;
    links[token.offset] = SampleLink(token.offset, token.end, '', hover);
  }

  static String? _typed(VariableElement variable) => switch (variable.type) {
    DynamicType() || InvalidType() => null,
    final type => '${_shown(type)} ${variable.name}',
  };

  static String _shown(DartType type) {
    final alias = type.alias;
    if (alias == null) return type.getDisplayString();
    final arguments = alias.typeArguments.map(_shown).join(', ');
    return [
      alias.element.name,
      if (arguments.isNotEmpty) '<$arguments>',
      if (type.nullabilitySuffix == NullabilitySuffix.question) '?',
    ].join();
  }

  void _name(Token token, Element? element) {
    if (!_link(token, element)) _hover(token, element);
  }

  bool _parameter(Token token, FormalParameterElement? parameter) {
    switch (parameter?.baseElement) {
      case null:
        return false;
      case SuperFormalParameterElement(:final superConstructorParameter?):
        return _parameter(token, superConstructorParameter);
      case FieldFormalParameterElement(:final field?) when _link(token, field):
        return true;
      case final own:
        final owner = own.enclosingElement;
        return owner is ExecutableElement && _link(token, owner);
    }
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    _name(node.token, node.writeOrReadElement);
  }

  @override
  void visitNamedType(NamedType node) {
    _link(node.name, node.element);
    super.visitNamedType(node);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    final constructor = node.element;
    final name = node.name;
    if (name == null || constructor == null) {
      _link(node.type.name, node.type.element);
    } else {
      _link(node.type.name, constructor);
      _link(name.token, constructor);
    }
    node.type.typeArguments?.accept(this);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    _parameter(node.name, node.correspondingParameter);
    super.visitNamedArgument(node);
  }

  @override
  void visitExtensionOverride(ExtensionOverride node) {
    _link(node.name, node.element);
    super.visitExtensionOverride(node);
  }

  @override
  void visitPatternField(PatternField node) {
    if (node.name?.name case final name?) _name(name, node.element);
    super.visitPatternField(node);
  }

  @override
  void visitSuperFormalParameter(SuperFormalParameter node) {
    _parameter(node.name, node.declaredFragment?.element);
    super.visitSuperFormalParameter(node);
  }

  @override
  void visitRegularFormalParameter(RegularFormalParameter node) {
    if ((node.name, node.type) case (final name?, null)) {
      _hover(name, node.declaredFragment?.element);
    }
    super.visitRegularFormalParameter(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (node.parent case VariableDeclarationList(type: null)) {
      _hover(node.name, node.declaredFragment?.element);
    }
    super.visitVariableDeclaration(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    if (node.type == null) _hover(node.name, node.declaredFragment?.element);
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    if (node.type == null) _hover(node.name, node.declaredFragment?.element);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitAssignedVariablePattern(AssignedVariablePattern node) {
    _name(node.name, node.element);
    super.visitAssignedVariablePattern(node);
  }
}
