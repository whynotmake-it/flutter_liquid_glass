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
///    such as `show(gauge);` read as a declaration, never resolved) or one
///    is a `const` instance variable (a top-level constant);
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
  final assumptions = _Assumptions.read(
    File('${package.root}/$docSampleAssumptions'),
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
  final written = <String, _Generated>{};
  for (final sample in samples) {
    final generated = _Generated.of(sample, imports, assumptions);
    if (generated == null) {
      failures.add(
        '${sample.file}:${sample.line}: the sample parses neither as '
        'members, declarations, statements nor an expression.',
      );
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

final class _Sample {
  const _Sample(this.file, this.line, this.lines);

  final String file;

  final int line;

  final List<String> lines;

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

List<_Sample> _samples(String root, String lib) {
  final files = [
    for (final entity in Directory(lib).listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart')) entity,
  ];
  files.sort((a, b) => a.path.compareTo(b.path));
  final base = Directory(root).absolute.uri.path;
  final samples = <_Sample>[];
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
        _Sample(relative, start + 1, [
          for (final line in lines.sublist(start, end))
            line.replaceFirst(_docPrefix, ''),
        ]),
      );
      i = end;
    }
  }
  return samples;
}

List<_Sample> _markdownSamples(String root) {
  final files = [
    File('$root/README.md'),
    if (Directory('$root/skills').existsSync())
      for (final entity in Directory('$root/skills').listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.md')) entity,
  ].where((file) => file.existsSync()).toList();
  files.sort((a, b) => a.path.compareTo(b.path));
  final base = Directory(root).absolute.uri.path;
  final samples = <_Sample>[];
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
        _Sample(relative, start + 1, [
          for (final line in lines.sublist(start, end)) line.outdented(indent),
        ]),
      );
      i = end;
    }
  }
  return samples;
}

final class _Assumptions {
  _Assumptions(this.shared, this.sections);

  factory _Assumptions.read(File file) {
    final shared = <(int, String)>[];
    final sections = <String, List<(int, String)>>{};
    if (!file.existsSync()) return _Assumptions(shared, sections);
    var into = shared;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final header = _header.firstMatch(line);
      if (header != null) {
        into = sections.putIfAbsent(header[1]!, () => []);
      } else if (!line.startsWith('#')) {
        into.add((i + 1, line));
      }
    }
    return _Assumptions(shared, sections);
  }

  static final _header = RegExp(r'^# (lib/\S+\.dart|\S+\.md)\s*$');

  final List<(int, String)> shared;

  final Map<String, List<(int, String)>> sections;
}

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

final class _Generated {
  _Generated(this.text, this.segments);

  static _Generated? of(
    _Sample sample,
    List<String> imports,
    _Assumptions assumptions,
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
    final declared = [
      ...assumptions.shared,
      ...?assumptions.sections[sample.file],
    ];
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
    for (final (line, text) in declared) {
      if (text.startsWith('import ')) {
        segments.add(_Segment(out.length + 1, 1, docSampleAssumptions, line));
        out.add(text);
      }
    }
    for (final (line, text) in declared) {
      if (!text.startsWith('import ')) {
        segments.add(_Segment(out.length + 1, 1, docSampleAssumptions, line));
        out.add(text);
      }
    }
    final (:before, :body, :after) = wrapped;
    out.addAll(before);
    segments.add(
      _Segment(out.length + 1, body.length, sample.file, sample.line),
    );
    out.addAll(body);
    out.addAll(after);
    return _Generated('${out.join('\n')}\n', segments);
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
            member is MethodDeclaration && member.body is EmptyFunctionBody ||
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
    body[0] = body[0].replaceFirstMapped(_label, (match) => match[1]!);
    final last = body.lastIndexWhere((line) => line.trim().isNotEmpty);
    if (last >= 0 && body[last].trimRight().endsWith(',')) {
      final trimmed = body[last].trimRight();
      body[last] = trimmed.substring(0, trimmed.length - 1);
    }
    return body;
  }

  final String text;

  final List<_Segment> segments;

  String locate(int line, String generated) {
    for (final segment in segments) {
      if (line >= segment.from && line < segment.from + segment.count) {
        return '${segment.file}:${segment.line + line - segment.from}';
      }
    }
    return '$generated:$line';
  }
}
