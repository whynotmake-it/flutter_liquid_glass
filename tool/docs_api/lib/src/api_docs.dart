import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:docs_api/src/ids.dart';
import 'package:docs_api/src/notes.dart';

/// The Markdown text of the doc comments of a set of libraries, by the
/// element each documents, and the source text of their constants.
final class DocTexts {
  DocTexts._(this._ids, this._docs, this._sources, this._sdk);

  final SymbolIds _ids;
  final Map<Element, String> _docs;
  final Map<Element, String> _sources;
  final _SdkDocs _sdk;

  /// The comment references that name nothing the analyzer knows, and the
  /// directives that are neither templates nor macros, as
  /// `<path>:<line>: <text>`.
  final List<String> problems = [];

  /// Resolves [libraries] (paths of defining units) and reads their doc
  /// comments. A template of any of them expands in all of them. Problems
  /// name files relative to [root].
  static Future<DocTexts> read(
    AnalysisSession session,
    SymbolIds ids,
    Iterable<String> libraries, {
    required String root,
  }) async {
    final docs = <Element, String>{};
    final sources = <Element, String>{};
    final templates = <String, String>{};
    final problems = <String>[];
    for (final path in libraries) {
      final result = await session.getResolvedLibrary(path);
      if (result is! ResolvedLibraryResult) {
        throw StateError('Cannot resolve $path: $result');
      }
      for (final unit in result.units) {
        unit.unit.accept(
          _CommentReader(
            ids: ids,
            library: result.element,
            path: unit.path.startsWith('$root/')
                ? unit.path.substring(root.length + 1)
                : unit.path,
            content: unit.content,
            lines: unit.lineInfo,
            docs: docs,
            sources: sources,
            templates: templates,
            problems: problems,
          ),
        );
      }
    }
    final texts = DocTexts._(
      ids,
      docs.map(
        (element, doc) => MapEntry(
          element,
          withoutPrivateNotes(_expand(doc, templates, problems)),
        ),
      ),
      sources,
      _SdkDocs(ids),
    );
    texts.problems.addAll(problems);
    return texts;
  }

  /// The doc comment of [element] itself as Markdown, or null without one.
  ///
  /// A link to an element is `[text](api:<id>)` for what the site documents
  /// and has a web address for the rest. For an element of another package
  /// it is the first paragraph of its docs.
  String? of(Element element) {
    final target = element.baseElement;
    if (_docs[target] case final doc?) return doc;
    if (target is PropertyInducingElement && target.isOriginGetterSetter) {
      return switch ((target.getter, target.setter)) {
        (final getter?, _) when of(getter) != null => of(getter),
        (_, final setter?) => of(setter),
        _ => null,
      };
    }
    return _ids.isDocumented(target) ? null : _sdk.summaryOf(target);
  }

  /// The source text of the initializer of the constant or field [element],
  /// or of the arguments of an enum value.
  String? sourceOf(Element element) => _sources[element.baseElement];
}

/// The first paragraph of the Markdown [doc].
String firstParagraph(String doc) {
  final lines = <String>[];
  for (final line in doc.trimLeft().split('\n')) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('```')) break;
    lines.add(line);
  }
  return lines.join('\n');
}

/// The sentences of the Markdown [doc] that name the parameter [name], from
/// the first paragraph or list item that does; null when none does.
String? mentionOf(String doc, String name) {
  final code = _code(name);
  if (!doc.contains(code)) return null;
  var fenced = false;
  final paragraphs = <List<String>>[[]];
  for (final line in doc.split('\n')) {
    if (_fence.hasMatch(line)) fenced = !fenced;
    final isBreak = line.trim().isEmpty || _item.hasMatch(line);
    if (isBreak || fenced) paragraphs.add([]);
    if (!fenced) paragraphs.last.add(line.trim());
  }
  for (final paragraph in paragraphs) {
    final text = paragraph.join(' ').replaceFirst(_item, '').trim();
    if (!text.contains(code)) continue;
    return [
      for (final sentence in text.split(_sentenceEnd))
        if (sentence.contains(code)) sentence,
    ].join(' ');
  }
  return null;
}

final _item = RegExp(r'^\s*(?:[-*]|\d+\.)\s+');
final _sentenceEnd = RegExp(r'(?<=(?<!e\.g|i\.e)[.!?])\s+(?=[A-Z\[`])');
final _fence = RegExp(r'^\s*(```|~~~)');
final _macro = RegExp(r'\{@macro ([^\s}]+)\}');
final _template = RegExp(
  r'^[ ]*\{@template ([^\s}]+)\}[ ]*\n(.*?)^[ ]*\{@endtemplate\}[ ]*$',
  multiLine: true,
  dotAll: true,
);

/// A bracketed name the analyzer read no reference in: `[new Name]`, or a name
/// Markdown could take for a link label, as in `[first] [second]` and
/// `[name]: text`.
final _leftover = RegExp(
  r'(?<![\]\w])\[((?:new |const |operator )?[A-Za-z_$][\w$]*(?:\.[\w$]+)*'
  r'(?:\(\))?)\](?!\(|\[\]|:\s*(?:<|\w+:))',
);

String _expand(
  String doc,
  Map<String, String> templates,
  List<String> problems, [
  Set<String> open = const {},
]) => doc.replaceAllMapped(_macro, (match) {
  final name = match[1]!;
  final text = templates[name];
  if (text == null || open.contains(name)) {
    problems.add('no template {@macro $name}');
    return '';
  }
  return _expand(text, templates, problems, {...open, name}).trim();
});

String _code(String text) => '`$text`';

String _link(String text, ElementLink link) => switch (link) {
  (id: final id?, url: _) => '[${_code(text)}](api:${_escape(id)})',
  (id: _, url: final url?) => '[${_code(text)}]($url)',
  _ => _code(text),
};

String _escape(String id) => id.replaceAll(' ', '%20');

String _stripMarker(String line) {
  final text = line.trimLeft();
  if (!text.startsWith('///')) return text;
  final body = text.substring(3);
  return body.startsWith(' ') ? body.substring(1) : body;
}

/// [text] with [replace] applied to what lies outside code spans and fenced
/// code.
String _outsideCode(String text, String Function(String) replace) {
  var fenced = false;
  final out = <String>[];
  for (final line in text.split('\n')) {
    if (_fence.hasMatch(line)) {
      fenced = !fenced;
      out.add(line);
      continue;
    }
    final parts = line.split('`');
    if (!fenced) {
      for (var index = 0; index < parts.length; index += 2) {
        parts[index] = replace(parts[index]);
      }
    }
    out.add(parts.join('`'));
  }
  return out.join('\n');
}

final class _CommentReader extends RecursiveAstVisitor<void> {
  _CommentReader({
    required this.ids,
    required this.library,
    required this.path,
    required this.content,
    required this.lines,
    required this.docs,
    required this.sources,
    required this.templates,
    required this.problems,
  });

  final SymbolIds ids;
  final LibraryElement library;
  final String path;
  final String content;
  final LineInfo lines;
  final Map<Element, String> docs;
  final Map<Element, String> sources;
  final Map<String, String> templates;
  final List<String> problems;

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {}

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {}

  /// Whether the comment being read shows on the site, so its problems count.
  var _shown = false;

  @override
  void visitComment(Comment node) {
    final elements = _documented(node.parent);
    if (elements.isEmpty) return;
    _shown = elements.any(_isShown);
    var text = _markdown(node, elements.first);
    for (final match in _template.allMatches(text)) {
      templates[match[1]!] = match[2]!;
    }
    text = text.replaceAllMapped(_template, (match) => match[2]!.trimRight());
    for (final element in elements) {
      docs[element] = text.trim();
    }
  }

  bool _isShown(Element element) => switch (element) {
    LibraryElement(:final uri) => !uri.path.contains('/src/'),
    FormalParameterElement(:final enclosingElement?) =>
      ids.idOf(enclosingElement) != null,
    _ => ids.idOf(element) != null,
  };

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final element = node.declaredFragment?.element;
    final initializer = node.initializer;
    if (element != null && initializer != null) {
      sources[element] = _dedented(initializer);
    }
    super.visitVariableDeclaration(node);
  }

  @override
  void visitEnumConstantDeclaration(EnumConstantDeclaration node) {
    final element = node.declaredFragment?.element;
    final arguments = node.arguments;
    if (element != null && arguments != null) {
      sources[element] = _dedented(arguments);
    }
    super.visitEnumConstantDeclaration(node);
  }

  /// The source of [node], its later lines moved left by the indent of the
  /// line it starts on.
  String _dedented(AstNode node) {
    final start = lines.getOffsetOfLine(
      lines.getLocation(node.offset).lineNumber - 1,
    );
    final indent = RegExp('[ ]*').matchAsPrefix(content, start)![0]!;
    return content
        .substring(node.offset, node.end)
        .replaceAll('\n$indent', '\n');
  }

  List<Element> _documented(AstNode? node) => switch (node) {
    LibraryDirective() => [library],
    FieldDeclaration(:final fields) => _variables(fields),
    TopLevelVariableDeclaration(:final variables) => _variables(variables),
    PrimaryConstructorBody(:final declaration) => [
      ?declaration?.declaredFragment?.element,
    ],
    FormalParameter(:final declaredFragment) => [
      if (declaredFragment?.element case final element?) ...[
        element,
        if (element case FieldFormalParameterElement(
          isDeclaring: true,
          :final field?,
        ))
          field,
      ],
    ],
    Declaration(:final declaredFragment) => [?declaredFragment?.element],
    _ => const [],
  };

  List<Element> _variables(VariableDeclarationList list) => [
    for (final variable in list.variables) ?variable.declaredFragment?.element,
  ];

  String _markdown(Comment comment, Element documented) {
    final references = comment.references.toList();
    references.sort((a, b) => a.offset.compareTo(b.offset));
    final out = <String>[];
    for (final token in comment.tokens) {
      final text = StringBuffer();
      var from = token.offset;
      for (final reference in references) {
        if (reference.offset < token.offset || reference.end > token.end) {
          continue;
        }
        final open = content.lastIndexOf('[', reference.offset);
        final close = content.indexOf(']', reference.end);
        if (open < from || close < 0 || close >= token.end) continue;
        text.write(content.substring(from, open));
        text.write(
          _reference(
            reference,
            documented,
            content.substring(open + 1, close),
          ),
        );
        from = close + 1;
      }
      text.write(content.substring(from, token.end));
      out.add(_stripMarker('$text'));
    }
    final text = out.join('\n');
    for (final match in RegExp(r'\{@(\w+)').allMatches(text)) {
      if (!const {'template', 'endtemplate', 'macro'}.contains(match[1])) {
        _problem(comment, 'directive ${match[0]}}');
      }
    }
    return _outsideCode(
      text,
      (part) => part.replaceAllMapped(_leftover, (match) {
        final text = match[1]!;
        final element = _lookUp(documented, text);
        if (element != null) return _linked(comment, element, text);
        _problem(comment, '[$text] is no reference');
        return _code(text);
      }),
    );
  }

  String _reference(
    CommentReference reference,
    Element documented,
    String text,
  ) {
    var element = switch (reference.expression) {
      Identifier(:final element) => element,
      PropertyAccess(:final propertyName) => propertyName.element,
      _ => null,
    };
    if (documented is LibraryElement) element ??= _lookUp(documented, text);
    if (element == null) {
      _problem(reference, '[$text] resolves to nothing');
      return _code(text);
    }
    return _linked(reference, element, text);
  }

  String _linked(AstNode node, Element element, String text) {
    final link = ids.linkOf(element);
    if (link == noLink && _wantsLink(element)) {
      _problem(node, '[$text] is not public');
    }
    return _link(text, link);
  }

  bool _wantsLink(Element element) => switch (element.baseElement) {
    FieldFormalParameterElement() => true,
    FormalParameterElement() || TypeParameterElement() => false,
    _ => true,
  };

  void _problem(AstNode node, String text) {
    if (!_shown) return;
    problems.add('$path:${lines.getLocation(node.offset).lineNumber}: $text');
  }
}

/// The docs of the Dart and Flutter SDKs' elements, whose comments are not
/// resolved: a reference in them is looked up in the scope it stands in.
final class _SdkDocs {
  _SdkDocs(this._ids);

  final SymbolIds _ids;
  final _summaries = <Element, String?>{};

  late final Map<String, String> _templates = {
    if (_ids.packages['flutter'] case final flutter?)
      for (final file in Directory('${flutter.lib}/src').listSync(
        recursive: true,
      ))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in _template.allMatches(_strip(file)))
            match[1]!: match[2]!,
  };

  String _strip(File file) {
    final text = file.readAsStringSync();
    if (!text.contains('{@template')) return '';
    return text.split('\n').map(_stripMarker).join('\n');
  }

  String? summaryOf(Element element) => _summaries[element] ??= _read(element);

  String? _read(Element element) {
    final comment = element.documentationComment;
    if (comment == null) return null;
    var text = comment.split('\n').map(_stripMarker).join('\n');
    if (_macro.hasMatch(firstParagraph(text))) {
      text = _expand(text, _templates, []);
    }
    text = text.replaceAll(RegExp(r'^\{@\w+[^}]*\}$', multiLine: true), '');
    final summary = _outsideCode(
      firstParagraph(text),
      (part) => part.replaceAllMapped(_leftover, (match) {
        final target = _lookUp(element, match[1]!);
        return _link(match[1]!, target == null ? noLink : _ids.linkOf(target));
      }),
    );
    return summary.isEmpty ? null : summary;
  }
}

/// What the dotted name [reference] means in the docs of [from]: a parameter
/// of its own, a member of the type around it, or a name in its library's
/// scope; for a library, a name it exports. Null for nothing.
Element? _lookUp(Element from, String reference) {
  final [first, ...rest] = reference.split('.');
  var found = from is LibraryElement ? from.exportNamespace.get2(first) : null;
  Element? around = from;
  while (found == null && around != null && around is! LibraryElement) {
    found = switch (around) {
      ExecutableElement(:final formalParameters) =>
        formalParameters
            .where((parameter) => parameter.name == first)
            .firstOrNull,
      InstanceElement() => _member(around, first),
      _ => null,
    };
    around = around.enclosingElement;
  }
  for (Fragment? scope = from.firstFragment; found == null && scope != null;) {
    if (scope is LibraryFragment) found = scope.scope.lookup(first).getter;
    scope = scope.enclosingFragment;
  }
  for (final name in rest) {
    found = found is InstanceElement ? _member(found, name) : null;
  }
  return found;
}

Element? _member(InstanceElement type, String name) {
  final own =
      type.getField(name) ??
      type.getMethod(name) ??
      (type is InterfaceElement ? type.getNamedConstructor(name) : null);
  if (own != null || type is! InterfaceElement) return own;
  return type.getInheritedMember(Name(type.library.uri, name));
}
