/// Reads the declarations of a Dart file as they are written, with their doc
/// comments and without their bodies. It knows the syntax this package and its
/// neighbours use, not the types behind it.
library;

/// What a declaration is.
enum DeclarationKind() {
  /// A class, mixin, enum or extension.
  type,

  /// A constructor of a class.
  constructor,

  /// A value of an enum.
  value,

  /// A field, a top-level variable, a getter or a setter.
  field,

  /// A function, a method or an operator.
  function,

  /// A typedef.
  alias,
}

/// One declaration of a file or of a type's body.
class Declaration({
  /// What it declares.
  required final DeclarationKind kind,

  /// Its name: `new` for an unnamed constructor.
  required final String name,

  /// The text up to its body, its value or its initializers, without the
  /// parameters.
  required final String head,

  /// The doc comment without its slashes, empty where it has none.
  required final String doc,

  /// Where the declaration starts, counted from one.
  required final int line,

  /// What it is called with, null where it takes no parameters.
  final List<Parameter>? parameters,

  /// The text between the parameters and the body.
  final String tail = '',

  /// What a type's body declares.
  final List<Declaration> members = const [],

  /// The names after `extends`, `with` and `on`.
  final List<String> supertypes = const [],

  /// The names after `implements`.
  final List<String> interfaces = const [],

  /// Whether it overrides a member of a supertype.
  final bool overrides = false,
}) {
  /// Creates the declaration of [name].
  this;

  /// Whether an app can name it.
  bool get isPublic => !name.startsWith('_');

  /// The first paragraph of [doc] on one line.
  String get summary => summaryOf(doc);
}

/// One parameter of a constructor or a function.
class Parameter({
  /// What an app calls it.
  required final String name,

  /// Its type as it is written, null where that stands at the field or at the
  /// superclass's parameter it passes on.
  required final String? type,

  /// The doc comment without its slashes, empty where it has none.
  required final String doc,

  /// Whether it is passed by name.
  required final bool isNamed,

  /// Whether it has to be passed.
  required final bool isRequired,

  /// The value it has when it is not passed, as it is written.
  final String? defaultValue,

  /// Whether it goes to a parameter of the superclass (`super.`).
  final bool isSuper = false,
}) {
  /// Creates the parameter [name].
  this;
}

/// The first paragraph of [doc] on one line.
String summaryOf(String doc) =>
    doc.split('\n\n').first.replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();

/// The files that [source] exports, each with the names it shows, null for
/// all of them.
List<(String, Set<String>?)> exportsOf(String source) => [
  for (final match in _export.allMatches(source))
    (
      match.group(1)!,
      match.group(2)?.split(',').map((name) => name.trim()).toSet(),
    ),
];

/// The files that are part of [source].
List<String> partsOf(String source) => [
  for (final match in _part.allMatches(source)) match.group(1)!,
];

final _export = RegExp(
  r"^export\s+'([^']+)'(?:\s+show\s+([^;]+))?\s*;",
  multiLine: true,
);
final _part = RegExp("^part '([^']+)';", multiLine: true);

/// The declarations of the file that holds [source].
List<Declaration> readDeclarations(String source) =>
    _Reader(source, _tokensOf(source)).topLevel();

enum _TokenKind() {
  word,
  mark,
  text,
  doc,
}

class _Token(
  final _TokenKind kind,
  final int start,
  final int end,
  final String text,
) {
  bool isMark(String mark) => kind == .mark && text == mark;
  bool isWord(String word) => kind == .word && text == word;
}

final _word = RegExp(r'[A-Za-z0-9_$]+');
final _marks = RegExp(r'=>|==|<=|>=|!=|\?\?=|\?\?|\?\.|\.\.\.|&&|\|\||~/|.');

List<_Token> _tokensOf(String source) {
  final tokens = <_Token>[];
  var at = 0;
  while (at < source.length) {
    final char = source[at];
    if (char.trim().isEmpty) {
      at++;
      continue;
    }
    if (source.startsWith('//', at)) {
      final line = source.indexOf('\n', at);
      final end = line < 0 ? source.length : line;
      if (source.startsWith('///', at)) {
        tokens.add(_Token(.doc, at, end, source.substring(at + 3, end)));
      }
      at = end;
      continue;
    }
    if (source.startsWith('/*', at)) {
      final end = source.indexOf('*/', at);
      at = end < 0 ? source.length : end + 2;
      continue;
    }
    final raw =
        char == 'r' && at + 1 < source.length && '\'"'.contains(source[at + 1]);
    if (raw || char == "'" || char == '"') {
      final end = _endOfString(source, raw ? at + 1 : at, raw: raw);
      tokens.add(_Token(.text, at, end, source.substring(at, end)));
      at = end;
      continue;
    }
    if (_word.matchAsPrefix(source, at) case final word?) {
      tokens.add(_Token(.word, at, word.end, word.group(0)!));
      at = word.end;
      continue;
    }
    final mark = _marks.matchAsPrefix(source, at)!;
    tokens.add(_Token(.mark, at, mark.end, mark.group(0)!));
    at = mark.end;
  }
  return tokens;
}

int _endOfString(String source, int start, {required bool raw}) {
  final quote = source.startsWith(source[start] * 3, start)
      ? source[start] * 3
      : source[start];
  var at = start + quote.length;
  while (at < source.length && !source.startsWith(quote, at)) {
    if (!raw && source[at] == r'\') {
      at += 2;
    } else if (!raw && source.startsWith(r'${', at)) {
      at = _endOfInterpolation(source, at + 2);
    } else {
      at++;
    }
  }
  return at + quote.length;
}

int _endOfInterpolation(String source, int start) {
  var depth = 1;
  var at = start;
  while (at < source.length && depth > 0) {
    final char = source[at];
    if (char == "'" || char == '"') {
      at = _endOfString(source, at, raw: source[at - 1] == 'r');
      continue;
    }
    if (char == '{') depth++;
    if (char == '}') depth--;
    at++;
  }
  return at;
}

const _typeWords = {'class', 'mixin', 'enum', 'extension'};
const _typeModifiers = {
  'abstract',
  'sealed',
  'final',
  'base',
  'interface',
  'mixin',
  'macro',
  'augment',
};

/// What may stand before a type, a record's parentheses among them.
const _modifiers = {
  'static',
  'final',
  'late',
  'const',
  'external',
  'covariant',
  'abstract',
};
const _open = {'(', '[', '{'};
const _close = {')', ']', '}'};

/// What stands before a `{` that opens a set or a map and not a body.
const _beforeLiteral = {
  '=',
  ',',
  ':',
  '?',
  '(',
  '[',
  '>',
  '??',
  '&&',
  '||',
  'const',
};

class _Reader(final String source, final List<_Token> tokens) {
  var _at = 0;

  late final List<int> _lines = [
    0,
    for (final match in '\n'.allMatches(source)) match.end,
  ];

  _Token? get _next => _at < tokens.length ? tokens[_at] : null;

  List<Declaration> topLevel() {
    final found = <Declaration>[];
    while (_next != null) {
      if (_read(null) case final declaration?) found.add(declaration);
    }
    return found;
  }

  /// The declaration that starts here, null for a directive.
  Declaration? _read(String? owner) {
    final docs = <String>[];
    var overrides = false;
    for (var token = _next; token != null; token = _next) {
      if (token.kind == .doc) {
        docs.add(token.text);
        _at++;
      } else if (token.isMark('@')) {
        _at++;
        overrides |= _next?.isWord('override') ?? false;
        _at++;
        while (_next?.isMark('.') ?? false) {
          _at += 2;
        }
        if (_next?.isMark('(') ?? false) _skipGroup();
      } else {
        break;
      }
    }
    final start = _next;
    if (start == null) return null;
    final doc = _docOf(docs);
    if (owner == null && _startsType()) return _type(doc, start);
    return _member(owner, doc, start, overrides: overrides);
  }

  bool _startsType() {
    for (var at = _at; at < tokens.length; at++) {
      final token = tokens[at];
      if (token.kind != .word) return false;
      if (_typeWords.contains(token.text)) return true;
      if (!_typeModifiers.contains(token.text)) return false;
    }
    return false;
  }

  Declaration _type(String doc, _Token start) {
    var word = '';
    for (
      var token = _next;
      token != null &&
          token.kind == .word &&
          (_typeWords.contains(token.text) ||
              _typeModifiers.contains(token.text));
      token = _next
    ) {
      word = token.text;
      _at++;
    }
    if (_next?.isWord('type') ?? false) _at++;
    final isConst = _next?.isWord('const') ?? false;
    if (isConst) _at++;
    final name = _next!.text;
    _at++;
    if (_next?.isMark('<') ?? false) _skipAngles();
    var constructor = 'new';
    if (_next?.isMark('.') ?? false) {
      constructor = tokens[_at + 1].text;
      _at += 2;
    }
    final headEnd = tokens[_at - 1].end;
    List<Parameter>? parameters;
    var declared = const <Declaration>[];
    if (_next?.isMark('(') ?? false) {
      parameters = _parameters();
      if (word != 'extension') declared = _declared;
    }
    final tailStart = _next?.start ?? source.length;
    final supertypes = <String>[];
    final interfaces = <String>[];
    var into = supertypes;
    for (
      var token = _next;
      token != null && !token.isMark('{') && !token.isMark(';');
      token = _next
    ) {
      if (token.kind == .word) {
        if (const {'extends', 'with', 'on'}.contains(token.text)) {
          into = supertypes;
        } else if (token.text == 'implements') {
          into = interfaces;
        } else {
          into.add(token.text);
        }
        _at++;
      } else if (token.isMark('<')) {
        _skipAngles();
      } else if (token.isMark('(')) {
        _skipGroup();
      } else {
        _at++;
      }
    }
    final tail = source.substring(tailStart, _next?.start ?? source.length);
    final members = <Declaration>[];
    var constructorDoc = '';
    if (_next?.isMark('{') ?? false) {
      _at++;
      if (word == 'enum') _values(members);
      for (
        var token = _next;
        token != null && !token.isMark('}');
        token = _next
      ) {
        final member = _read(name);
        if (member == null) break;
        if (member.name == 'this') {
          constructorDoc = member.doc;
        } else {
          members.add(member);
        }
      }
    }
    _at++;
    final head = source
        .substring(start.start, headEnd)
        .replaceFirst(RegExp(r'\bconst '), '')
        .replaceFirst(RegExp(r'\.\w+$'), '');
    final isForSubtypes = RegExp(r'\b(?:abstract|sealed)\b').hasMatch(head);
    final hasConstructor =
        parameters != null ||
        members.any((member) => member.kind == .constructor);
    return Declaration(
      kind: .type,
      name: name,
      head: _flat(head),
      tail: _flat(tail),
      doc: doc,
      line: _lineOf(start.start),
      supertypes: supertypes,
      interfaces: interfaces,
      members: [
        if (word == 'class' &&
            (constructorDoc.isNotEmpty || !isForSubtypes) &&
            (parameters != null || !hasConstructor))
          Declaration(
            kind: .constructor,
            name: constructor,
            head:
                '${isConst ? 'const ' : ''}$name'
                '${constructor == 'new' ? '' : '.$constructor'}',
            doc: constructorDoc,
            line: _lineOf(start.start),
            parameters: parameters ?? const [],
          ),
        ...declared,
        ...members,
      ],
    );
  }

  /// The fields the parameters read last declare.
  var _declared = <Declaration>[];

  void _values(List<Declaration> into) {
    for (
      var token = _next;
      token != null && !token.isMark('}');
      token = _next
    ) {
      if (token.isMark(';')) {
        _at++;
        return;
      }
      final docs = <String>[];
      while (_next?.kind == .doc) {
        docs.add(_next!.text);
        _at++;
      }
      final name = _next!;
      if (name.kind != .word) return;
      _at++;
      if (_next?.isMark('<') ?? false) _skipAngles();
      if (_next?.isMark('.') ?? false) _at += 2;
      if (_next?.isMark('(') ?? false) _skipGroup();
      if (_next?.isMark(',') ?? false) _at++;
      into.add(
        Declaration(
          kind: .value,
          name: name.text,
          head: name.text,
          doc: _docOf(docs),
          line: _lineOf(name.start),
        ),
      );
    }
  }

  Declaration? _member(
    String? owner,
    String doc,
    _Token start, {
    required bool overrides,
  }) {
    List<Parameter>? parameters;
    int? headEnd;
    int? tailStart;
    var isAlias = false;
    _Token? name;
    _Token? before;
    int? end;
    scan:
    for (var token = _next; token != null; token = _next) {
      switch (token.text) {
        case _ when token.kind == .doc || token.kind == .text:
          _at++;
        case 'typedef' when identical(token, start):
          isAlias = true;
          _at++;
        case 'operator' when token.kind == .word:
          name = token;
          _at++;
          final first = _next!;
          while (!(_next?.isMark('(') ?? true) || identical(_next, first)) {
            _at++;
          }
        case '(':
          final previous = before;
          final names =
              previous != null &&
              (previous.kind == .word && !_modifiers.contains(previous.text) ||
                  previous.isMark('>') ||
                  name?.text == 'operator');
          if (parameters == null && names && !_isTypeAhead()) {
            headEnd = tokens[_at - 1].end;
            parameters = _parameters();
            tailStart = _next?.start;
          } else {
            _skipGroup();
          }
        case '[':
          _skipGroup();
        case '<':
          _skipAngles();
        case '=' when isAlias:
          headEnd ??= token.start;
          while (!(_next?.isMark(';') ?? true)) {
            _open.contains(_next!.text) ? _skipGroup() : _at++;
          }
          end = _next?.start;
          break scan;
        case ';':
          end = token.start;
          break scan;
        case '=' || '=>':
          end = token.start;
          _skipToSemicolon();
          break scan;
        case ':':
          end = token.start;
          _skipInitializers();
          break scan;
        case '{':
          end = token.start;
          _skipGroup();
          return _built(
            owner,
            doc,
            start,
            name,
            headEnd ?? end,
            tailStart,
            end,
            parameters,
            isAlias: isAlias,
            overrides: overrides,
          );
        case '}':
          _at++;
          return null;
        default:
          if (token.kind == .word && parameters == null) name = token;
          _at++;
      }
      before = token;
    }
    _at++;
    return _built(
      owner,
      doc,
      start,
      name,
      headEnd ?? end ?? start.end,
      tailStart,
      end ?? start.end,
      parameters,
      isAlias: isAlias,
      overrides: overrides,
    );
  }

  /// Whether the group ahead is a function type's or a record's, whose name
  /// is yet to come.
  bool _isTypeAhead() => tokens[_at - 1].isWord('Function');

  Declaration? _built(
    String? owner,
    String doc,
    _Token start,
    _Token? name,
    int headEnd,
    int? tailStart,
    int end,
    List<Parameter>? parameters, {
    required bool isAlias,
    required bool overrides,
  }) {
    if (const {'import', 'export', 'library', 'part'}.contains(start.text)) {
      return null;
    }
    if (name == null) return null;
    final head = _flat(source.substring(start.start, headEnd));
    final isConstructor =
        owner != null &&
        parameters != null &&
        RegExp(
          '^(?:const |factory |external )*${RegExp.escape(owner)}(?:\\.\\w+)?\$',
        ).hasMatch(head);
    final called = switch (name.text) {
      'operator' => head.substring(head.indexOf('operator')),
      final text when isConstructor && text == owner => 'new',
      final text => text,
    };
    if (isAlias) {
      final alias = RegExp(r'^typedef\s+(\w+)').firstMatch(head)!.group(1)!;
      return Declaration(
        kind: .alias,
        name: alias,
        head: _flat(source.substring(start.start, end)),
        doc: doc,
        line: _lineOf(start.start),
      );
    }
    return Declaration(
      kind: isConstructor
          ? .constructor
          : parameters != null
          ? .function
          : .field,
      name: called,
      head: head,
      tail: tailStart != null && tailStart < end
          ? _flat(source.substring(tailStart, end))
          : '',
      doc: doc,
      line: _lineOf(start.start),
      parameters: parameters,
      overrides: overrides,
    );
  }

  void _skipToSemicolon() {
    for (
      var token = _next;
      token != null && !token.isMark(';');
      token = _next
    ) {
      _open.contains(token.text) && token.kind == .mark ? _skipGroup() : _at++;
    }
  }

  void _skipInitializers() {
    for (
      var token = _next;
      token != null && !token.isMark(';');
      token = _next
    ) {
      if (token.kind != .mark || !_open.contains(token.text)) {
        _at++;
      } else if (token.text == '{' &&
          !_beforeLiteral.contains(tokens[_at - 1].text)) {
        _skipGroup();
        _at--;
        return;
      } else {
        _skipGroup();
      }
    }
  }

  void _skipGroup() {
    var depth = 0;
    for (var token = _next; token != null; token = _next) {
      _at++;
      if (token.kind != .mark) continue;
      if (_open.contains(token.text)) depth++;
      if (_close.contains(token.text) && --depth == 0) return;
    }
  }

  void _skipAngles() {
    var depth = 0;
    for (var token = _next; token != null; token = _next) {
      if (token.isMark('(')) {
        _skipGroup();
        continue;
      }
      _at++;
      if (token.isMark('<')) depth++;
      if (token.isMark('>') && --depth == 0) return;
    }
  }

  /// The parameters of the group ahead, and in [_declared] the fields that
  /// they declare.
  List<Parameter> _parameters() {
    final found = <Parameter>[];
    final fields = <Declaration>[];
    var named = false;
    var optional = false;
    _at++;
    for (
      var token = _next;
      token != null && !token.isMark(')');
      token = _next
    ) {
      if (token.isMark('{') || token.isMark('[')) {
        named = token.text == '{';
        optional = !named;
        _at++;
        continue;
      }
      if (token.isMark('}') || token.isMark(']') || token.isMark(',')) {
        _at++;
        continue;
      }
      final docs = <String>[];
      while (_next?.kind == .doc) {
        docs.add(_next!.text);
        _at++;
      }
      while (_next?.isMark('@') ?? false) {
        _at += 2;
        if (_next?.isMark('(') ?? false) _skipGroup();
      }
      final start = _next!;
      _Token? name;
      var nameIsSet = false;
      for (
        var part = _next;
        part != null &&
            !part.isMark(',') &&
            !part.isMark(')') &&
            !part.isMark('}') &&
            !part.isMark(']');
        part = _next
      ) {
        if (part.isMark('=')) nameIsSet = true;
        if (part.kind == .word && !nameIsSet) name = part;
        if (part.kind == .mark && _open.contains(part.text)) {
          _skipGroup();
        } else if (part.isMark('<') && !nameIsSet) {
          _skipAngles();
        } else {
          _at++;
        }
      }
      if (name == null) continue;
      final doc = _docOf(docs);
      final written = _flat(
        source.substring(start.start, tokens[_at - 1].end),
      );
      final parts = RegExp(
        r'^((?:required |covariant )*)(final |var )?(.*?)((?:this|super)\.)?'
        '${RegExp.escape(name.text)}(?: = (.*))?\$',
        dotAll: true,
      ).firstMatch(written);
      if (parts == null) continue;
      final type = parts.group(3)!.trim();
      final declares = parts.group(2) != null;
      found.add(
        Parameter(
          name: name.text.replaceFirst(RegExp('^_'), ''),
          type: type.isEmpty ? null : type,
          doc: doc,
          isNamed: named,
          isRequired: named ? written.startsWith('required ') : !optional,
          defaultValue: parts.group(5),
          isSuper: parts.group(4) == 'super.',
        ),
      );
      if (declares) {
        fields.add(
          Declaration(
            kind: .field,
            name: name.text,
            head: '${parts.group(2)}$type ${name.text}',
            doc: doc,
            line: _lineOf(start.start),
          ),
        );
      }
    }
    _at++;
    _declared = fields;
    return found;
  }

  int _lineOf(int offset) {
    var low = 0;
    var high = _lines.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      _lines[middle] <= offset ? low = middle : high = middle - 1;
    }
    return low + 1;
  }
}

String _docOf(List<String> lines) =>
    lines.map((line) => line.replaceFirst(' ', '')).join('\n').trim();

String _flat(String text) => text
    .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'(?<=[(\[<{]) (?=\S)'), '')
    .replaceAll(RegExp(r',? (?=[)\]>])'), '')
    .trim();
