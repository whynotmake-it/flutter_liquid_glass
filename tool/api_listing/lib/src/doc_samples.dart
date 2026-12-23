import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/error.dart';
import 'package:api_listing/src/package.dart';

/// The file, under a package's root, that declares the names the package's
/// dartdoc samples assume.
const docSampleAssumptions = 'test/doc_samples_assume.txt';

/// What [analyzeDocSamples] found in a package's dartdoc samples.
final class DocSampleReport {
  /// A report of [samples] analyzed and the [failures] found.
  const DocSampleReport({required this.samples, required this.failures});

  /// How many samples were analyzed.
  final int samples;

  /// Each compile error of a sample, as `lib/<path>:<line>: <message>
  /// (<code>)`, and each sample or assumption that could not be analyzed.
  final List<String> failures;
}

/// Analyzes every fenced ```` ```dart ```` sample in the `///` comments of
/// the Dart files under the `lib/` of the package rooted at [root], in its
/// `README.md` and in the Markdown files under its `skills/`, against the
/// package's public libraries. A Markdown sample may sit indented, as in a
/// list item: its lines lose the indent of its opening fence.
///
/// A sample is wrapped in the first of these shapes it parses as, with no
/// syntax error:
///
/// 1. members of `abstract class DocSample extends State<StatefulWidget>`,
///    unless they are only instance variables (read as statements, where
///    they can read each other), one is a method without a body (a call
///    such as `show(gauge);` read as a declaration, never resolved), one is
///    a `const` instance variable (a top-level constant) or one is `main`;
/// 2. top-level declarations, as written (a class, say, which cannot be a
///    member);
/// 3. the statements of an `async` method of that class;
/// 4. the expression an arrow method of that class returns, after dropping
///    a leading `name:` label and a trailing comma (a named argument).
///
/// Outside shape 2 the sample sees `context`, `setState`, `widget` and
/// `mounted`. A line that holds only `...` elides code and is read as a
/// comment.
///
/// Every sample imports each public library of the package (the Dart files
/// of `lib/` outside `lib/src/`); its own `import` lines are moved to the
/// top of the generated file. Names a sample uses but does not declare,
/// such as the app's own widgets or a value from the surrounding prose, are
/// declared in [docSampleAssumptions]: the lines before its first
/// `# <path>` header (`lib/<path>.dart`, `README.md` or a Markdown file of
/// `skills/`) are every sample's, the lines under a header only the samples
/// of that file's. `import` lines are moved to the top of the generated
/// file; other lines starting with `#` are comments.
///
/// Only diagnostics of error severity fail a sample: the package's lints are
/// for its code, not its samples. Each sample is written to its own file
/// under the package's `.dart_tool/doc_samples/`, cleared on every run.
/// The package must have been resolved (`flutter pub get`). [sdkPath] is the
/// Dart SDK to analyze against, by default the one of the Flutter checkout
/// that resolved the package.
Future<DocSampleReport> analyzeDocSamples(
  Directory root, {
  String? sdkPath,
}) async {
  final (:own, :packages) = resolvedPackage(root);
  final package = packages[own]!;
  final failures = <String>[];
  final samples = [
    ..._samples(package.root, package.lib),
    ..._markdownSamples(package.root),
  ];
  final assumptions = DocSampleAssumptions.read(
    File('${package.root}/$docSampleAssumptions'),
    name: docSampleAssumptions,
  );
  for (final file in assumptions.sections.keys) {
    if (!samples.any((sample) => sample.file == file)) {
      failures.add(
        '$docSampleAssumptions: the section "# $file" names a file with no '
        'dart sample.',
      );
    }
  }
  final out = Directory('${package.root}/.dart_tool/doc_samples');
  if (out.existsSync()) out.deleteSync(recursive: true);
  out.createSync(recursive: true);
  final imports = [
    for (final library in publicLibraries(package.lib))
      "import 'package:$own/$library';",
  ];
  final written = <String, GeneratedDocSample>{};
  for (final sample in samples) {
    final generated = GeneratedDocSample.of(sample, imports, assumptions);
    if (generated == null) {
      failures.add('${sample.file}:${sample.line}: $docSampleUnparsed');
      continue;
    }
    final path = '${out.path}/${sample.fileName}';
    File(path).writeAsStringSync(generated.text);
    written[File(path).absolute.path] = generated;
  }
  if (written.isEmpty) {
    return DocSampleReport(samples: samples.length, failures: failures);
  }
  final collection = AnalysisContextCollection(
    includedPaths: [out.absolute.path],
    sdkPath: sdkPath ?? dartSdk(packages),
  );
  try {
    final session = collection.contextFor(out.absolute.path).currentSession;
    for (final MapEntry(key: path, value: generated) in written.entries) {
      final result = await session.getErrors(path);
      if (result is! ErrorsResult) {
        failures.add('$path: not analyzed ($result).');
        continue;
      }
      for (final diagnostic in result.diagnostics) {
        if (diagnostic.diagnosticCode.severity != DiagnosticSeverity.ERROR) {
          continue;
        }
        final line = result.lineInfo.getLocation(diagnostic.offset).lineNumber;
        failures.add(
          '${generated.locate(line, path)}: ${diagnostic.message} '
          '(${diagnostic.diagnosticCode.lowerCaseName})',
        );
      }
    }
  } finally {
    await collection.dispose();
  }
  return DocSampleReport(samples: samples.length, failures: failures);
}

/// What fails a sample that has none of the shapes [analyzeDocSamples] reads.
const docSampleUnparsed =
    'the sample parses neither as members, declarations, statements nor an '
    'expression.';

/// The [lines] of a fenced Dart sample, without the indent of its fence. The
/// first stands at [line] of [file].
final class DocSample {
  /// A sample at [line] of [file].
  const DocSample(this.file, this.line, this.lines);

  /// The path the sample's failures and its section of the assumptions name.
  final String file;

  /// The line of [file] the sample starts at, from 1.
  final int line;

  /// The sample as written.
  final List<String> lines;

  /// A file name of the sample's own, for its generated file.
  String get fileName => '${file.replaceAll(_unsafe, '.')}.$line.dart';
}

final _unsafe = RegExp('[^A-Za-z0-9_]+');

extension on String {
  String outdented(int indent) =>
      length >= indent && substring(0, indent).trim().isEmpty
      ? substring(indent)
      : trimLeft();
}

final _open = RegExp(r'^\s*///\s?```dart\s*$');
final _close = RegExp(r'^\s*///\s?```\s*$');
final _docPrefix = RegExp(r'^\s*/// ?');
final _markdownOpen = RegExp(r'^(\s*)```dart\s*$');
final _markdownClose = RegExp(r'^\s*```\s*$');

List<DocSample> _samples(String root, String lib) {
  final files = [
    for (final entity in Directory(lib).listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart')) entity,
  ];
  files.sort((a, b) => a.path.compareTo(b.path));
  final base = Directory(root).absolute.uri.path;
  final samples = <DocSample>[];
  for (final file in files) {
    final relative = Uri.decodeComponent(
      file.absolute.uri.path.substring(base.length),
    );
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (!_open.hasMatch(lines[i])) continue;
      final start = i + 1;
      var end = start;
      while (end < lines.length && !_close.hasMatch(lines[end])) {
        end++;
      }
      samples.add(
        DocSample(relative, start + 1, [
          for (final line in lines.sublist(start, end))
            line.replaceFirst(_docPrefix, ''),
        ]),
      );
      i = end;
    }
  }
  return samples;
}

List<DocSample> _markdownSamples(String root) {
  final files = [
    File('$root/README.md'),
    if (Directory('$root/skills').existsSync())
      for (final entity in Directory('$root/skills').listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.md')) entity,
  ].where((file) => file.existsSync()).toList();
  files.sort((a, b) => a.path.compareTo(b.path));
  final base = Directory(root).absolute.uri.path;
  final samples = <DocSample>[];
  for (final file in files) {
    final relative = Uri.decodeComponent(
      file.absolute.uri.path.substring(base.length),
    );
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final open = _markdownOpen.firstMatch(lines[i]);
      if (open == null) continue;
      final indent = open[1]!.length;
      final start = i + 1;
      var end = start;
      while (end < lines.length && !_markdownClose.hasMatch(lines[end])) {
        end++;
      }
      samples.add(
        DocSample(relative, start + 1, [
          for (final line in lines.sublist(start, end)) line.outdented(indent),
        ]),
      );
      i = end;
    }
  }
  return samples;
}

/// A line of Dart that declares what samples assume, and where it was written.
typedef AssumedLine = ({String file, int line, String text});

/// The names samples use but do not declare: the [shared] ones, which every
/// sample sees, and those of the [sections] a `# <path>` header opens, which
/// only the samples of that file see.
final class DocSampleAssumptions {
  DocSampleAssumptions._(this.shared, this.sections);

  /// Reads [file], which failures call [name]. A missing file assumes
  /// nothing.
  factory DocSampleAssumptions.read(File file, {required String name}) {
    final assumptions = DocSampleAssumptions._([], {});
    var into = assumptions.shared;
    for (final line in _read(file, name)) {
      final header = _header.firstMatch(line.text);
      if (header != null) {
        into = assumptions.sections.putIfAbsent(header[1]!, () => []);
      } else if (!line.text.startsWith('#')) {
        into.add(line);
      }
    }
    return assumptions;
  }

  static final _header = RegExp(r'^# (lib/\S+\.dart|\S+\.mdx?)\s*$');

  static List<AssumedLine> _read(File file, String name) => [
    if (file.existsSync())
      for (final (index, text) in file.readAsLinesSync().indexed)
        (file: name, line: index + 1, text: text),
  ];

  /// The lines before the first header.
  final List<AssumedLine> shared;

  /// The lines under each header, by its path.
  final Map<String, List<AssumedLine>> sections;

  /// Adds the lines of [file], which failures call [name], to the section of
  /// the samples of [path].
  void addSection(String path, File file, {required String name}) {
    final section = sections.putIfAbsent(path, () => []);
    section.addAll(
      _read(file, name).where((line) => !line.text.startsWith('#')),
    );
  }

  /// The lines the samples of [file] see. A name of its section takes the
  /// place of a shared one, and a [declared] name, which the sample declares
  /// itself, the place of both.
  List<AssumedLine> linesFor(
    String file, {
    Set<String> declared = const {},
  }) {
    final section = _without(sections[file] ?? const [], declared);
    return [
      ..._without(shared, {...declared, ..._topLevelNames(_code(section))}),
      ...section,
    ];
  }

  static List<String> _code(List<AssumedLine> lines) => [
    for (final (file: _, line: _, :text) in lines)
      if (text.startsWith('import ')) '' else text,
  ];

  static List<AssumedLine> _without(
    List<AssumedLine> lines,
    Set<String> names,
  ) {
    if (lines.isEmpty || names.isEmpty) return lines;
    final parsed = parseString(
      content: _code(lines).join('\n'),
      throwIfDiagnostics: false,
    );
    final dropped = <int>{};
    for (final declaration in parsed.unit.declarations) {
      if (!_declaredNames(declaration).any(names.contains)) continue;
      final first = parsed.lineInfo.getLocation(declaration.offset).lineNumber;
      final last = parsed.lineInfo.getLocation(declaration.end).lineNumber;
      dropped.addAll([for (var line = first; line <= last; line++) line - 1]);
    }
    return [
      for (final (index, line) in lines.indexed)
        if (!dropped.contains(index)) line,
    ];
  }
}

Set<String> _topLevelNames(List<String> lines) => {
  for (final declaration in parseString(
    content: lines.join('\n'),
    throwIfDiagnostics: false,
  ).unit.declarations)
    ..._declaredNames(declaration),
};

Iterable<String> _declaredNames(CompilationUnitMember declaration) =>
    switch (declaration) {
      ClassDeclaration(:final namePart) => [namePart.typeName.lexeme],
      EnumDeclaration(:final namePart) => [namePart.typeName.lexeme],
      ExtensionTypeDeclaration(:final namePart) => [namePart.typeName.lexeme],
      MixinDeclaration(:final name) ||
      FunctionDeclaration(:final name) ||
      TypeAlias(:final name) => [name.lexeme],
      ExtensionDeclaration(:final name?) => [name.lexeme],
      TopLevelVariableDeclaration(:final variables) => [
        for (final variable in variables.variables) variable.name.lexeme,
      ],
      _ => const [],
    };

final class _Segment {
  const _Segment(this.from, this.count, this.file, this.line);

  final int from;

  final int count;

  final String file;

  final int line;
}

const _prefix = 'doc_sample';

const _head =
    'abstract class DocSample extends '
    '$_prefix.State<$_prefix.StatefulWidget> {';

final _label = RegExp(r'^(\s*)[A-Za-z_]\w*:\s');

/// The Dart library a sample is analyzed as.
final class GeneratedDocSample {
  GeneratedDocSample._(this.text, this._sample, this._segments);

  /// Wraps [sample] in the first shape it parses as (see
  /// [analyzeDocSamples]), below [imports] and what [assumptions] declare for
  /// its file; null when it parses as none.
  ///
  /// A line of the sample keeps its columns, so a position in the library is
  /// one in the sample (see [sampleLine]). What the sample declares itself is
  /// left out of the assumptions.
  static GeneratedDocSample? of(
    DocSample sample,
    List<String> imports,
    DocSampleAssumptions assumptions,
  ) {
    final lines = [
      for (final line in sample.lines)
        if (line.trim() == '...')
          '// ...'
        else if (line.startsWith('import '))
          '// $line'
        else
          line,
    ];
    final wrapped = _wrap(lines);
    if (wrapped == null) return null;
    final (:before, :body, :after) = wrapped;
    final declared = assumptions.linesFor(
      sample.file,
      declared: before.isEmpty ? _topLevelNames(body) : const {},
    );
    final out = <String>[
      "import 'package:flutter/widgets.dart' as $_prefix;",
      ...imports,
    ];
    final segments = <_Segment>[];
    for (final (index, line) in sample.lines.indexed) {
      if (line.startsWith('import ')) {
        segments.add(
          _Segment(out.length + 1, 1, sample.file, sample.line + index),
        );
        out.add(line);
      }
    }
    for (final (:file, :line, :text) in declared) {
      if (text.startsWith('import ')) {
        segments.add(_Segment(out.length + 1, 1, file, line));
        out.add(text);
      }
    }
    for (final (:file, :line, :text) in declared) {
      if (!text.startsWith('import ')) {
        segments.add(_Segment(out.length + 1, 1, file, line));
        out.add(text);
      }
    }
    out.addAll(before);
    segments.add(
      _Segment(out.length + 1, body.length, sample.file, sample.line),
    );
    out.addAll(body);
    out.addAll(after);
    return GeneratedDocSample._('${out.join('\n')}\n', sample, segments);
  }

  static ({List<String> before, List<String> body, List<String> after})? _wrap(
    List<String> lines,
  ) {
    final shapes = [
      (before: [_head], body: lines, after: ['}']),
      (before: <String>[], body: lines, after: <String>[]),
      (
        before: [_head, 'Future<void> sample() async {'],
        body: lines,
        after: ['}', '}'],
      ),
      (
        before: [_head, 'Object? sample() =>'],
        body: _expression(lines),
        after: [';', '}'],
      ),
    ];
    var from = 0;
    if (_parse(shapes.first)?.declarations.single case ClassDeclaration(
      body: ClassBody(:final members),
    )) {
      if (members.every(
        (member) => member is FieldDeclaration && !member.isStatic,
      )) {
        from = 2;
      } else if (members.any(
        (member) =>
            member is MethodDeclaration &&
                (member.body is EmptyFunctionBody ||
                    member.name.lexeme == 'main') ||
            member is FieldDeclaration &&
                !member.isStatic &&
                member.fields.isConst,
      )) {
        from = 1;
      } else {
        return shapes.first;
      }
    }
    for (final shape in shapes.skip(from)) {
      if (_parse(shape) != null) return shape;
    }
    return null;
  }

  static CompilationUnit? _parse(
    ({List<String> before, List<String> body, List<String> after}) shape,
  ) {
    final text = [...shape.before, ...shape.body, ...shape.after].join('\n');
    final parsed = parseString(content: text, throwIfDiagnostics: false);
    return parsed.errors.isEmpty ? parsed.unit : null;
  }

  static List<String> _expression(List<String> lines) {
    final body = [...lines];
    if (body.isEmpty) return body;
    body[0] = body[0].replaceFirstMapped(
      _label,
      (match) => ' ' * match[0]!.length,
    );
    final last = body.lastIndexWhere((line) => line.trim().isNotEmpty);
    if (last >= 0 && body[last].trimRight().endsWith(',')) {
      final trimmed = body[last].trimRight();
      body[last] = trimmed.substring(0, trimmed.length - 1);
    }
    return body;
  }

  /// The library's source.
  final String text;

  final DocSample _sample;

  final List<_Segment> _segments;

  /// The index in the sample's lines of the one at [line] of [text]; null for
  /// a line the sample does not hold.
  int? sampleLine(int line) {
    for (final segment in _segments) {
      if (segment.file == _sample.file &&
          line >= segment.from &&
          line < segment.from + segment.count) {
        return segment.line - _sample.line + line - segment.from;
      }
    }
    return null;
  }

  /// Where [line] of [text] was written, as `<file>:<line>`; a line of the
  /// wrapping is one of the file called [generated].
  String locate(int line, String generated) {
    for (final segment in _segments) {
      if (line >= segment.from && line < segment.from + segment.count) {
        return '${segment.file}:${segment.line + line - segment.from}';
      }
    }
    return '$generated:$line';
  }
}
