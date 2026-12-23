import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:api_listing/src/doc_samples.dart';
import 'package:api_listing/src/package.dart';
import 'package:docs_api/src/samples_analysis.dart';
import 'package:docs_api/src/samples_links.dart';
import 'package:docs_api/src/samples_site.dart';
import 'package:docs_api/src/samples_views.dart';
import 'package:path/path.dart' as p;

/// What the analysis of one piece of Dart gave.
final class UnitReport {
  /// The [views] of a piece of Dart and what [failures] it has.
  const UnitReport({
    this.failures = const [],
    this.views = const {},
    this.uses = const [],
  });

  /// The report [toJson] wrote, which had no failure.
  factory UnitReport.fromJson(Map<String, Object?> json) => UnitReport(
    views: {
      for (final MapEntry(:key, :value)
          in (json['views']! as Map<String, Object?>).entries)
        key: SampleView.fromJson(value! as Map<String, Object?>),
    },
    uses: [...(json['uses']! as List<Object?>).cast<String>()],
  );

  /// Each failure as `<file>:<line>: <message> (<code>)`.
  final List<String> failures;

  /// The views by name: [wholeView], [codeView] or [regionView].
  final Map<String, SampleView> views;

  /// The ids of the documented symbols the Dart uses, most telling first.
  final List<String> uses;

  /// The report without its failures.
  Map<String, Object?> toJson() => {
    'views': {
      for (final MapEntry(:key, :value) in views.entries) key: value.toJson(),
    },
    'uses': uses,
  };
}

/// The view of everything the site shows of a file or fence.
const wholeView = 'whole';

/// The view of the part of a demo its page shows.
const codeView = 'code';

/// The view of the region called [name].
String regionView(String name) => 'region:$name';

/// The libraries a fence sees beside the documented packages', where the
/// config has their package.
const _imports = [
  "import 'dart:async';",
  "import 'dart:math' as math;",
  "import 'dart:ui' show FragmentProgram, FragmentShader, ImageFilter;",
  "import 'dart:ui' show lerpDouble;",
  "import 'package:cupertino_ui/cupertino_ui.dart';",
  "import 'package:flutter/foundation.dart';",
  "import 'package:flutter/gestures.dart';",
  "import 'package:flutter/physics.dart';",
  "import 'package:flutter/rendering.dart';",
  "import 'package:flutter/scheduler.dart';",
  "import 'package:flutter/services.dart';",
  "import 'package:flutter/widgets.dart';",
  "import 'package:flutter_test/flutter_test.dart';",
];

final _importedUri = RegExp("'([^']+)'");

/// The import lines of a fence that brings none of its own.
List<String> fenceImports(SamplePackages packages) => [
  for (final line in _imports)
    if (switch (Uri.parse(_importedUri.firstMatch(line)![1]!)) {
      Uri(scheme: 'dart', path: 'ui') => packages.byName.containsKey(
        'sky_engine',
      ),
      Uri(scheme: 'dart') => true,
      Uri(:final pathSegments) => packages.byName.containsKey(
        pathSegments.first,
      ),
    })
      line,
  for (final name in packages.documented)
    for (final library in publicLibraries(packages.byName[name]!.lib))
      "import 'package:$name/$library';",
];

bool _isImport(String line) => line.startsWith('import ');

/// Analyzes [fence] as a file in the folder [scratch], below [imports] and
/// what [assumptions] declare for its page. Where an import of the fence's or
/// its page's own brings a name one of [imports] brings too, theirs counts.
Future<UnitReport> analyzeFence(
  PageFence fence, {
  required SampleAnalysis analysis,
  required String scratch,
  required List<String> imports,
  required DocSampleAssumptions assumptions,
}) async {
  final sample = fence.sample;
  final generated = GeneratedDocSample.of(sample, imports, assumptions);
  if (generated == null) {
    return UnitReport(
      failures: ['${fence.shown}:${sample.line}: $docSampleUnparsed (parse)'],
    );
  }
  final name = '${sample.fileName.replaceFirst('.dart', '')}.${fence.hash}';
  var library = generated;
  var result = await analysis.resolve(
    p.join(scratch, '$name.dart'),
    library.text,
  );
  final own = sample.lines.any(_isImport);
  final assumed = assumptions
      .linesFor(sample.file)
      .any((line) => _isImport(line.text));
  final hidden = {
    if (own || assumed)
      for (final diagnostic in result.diagnostics)
        if (diagnostic.diagnosticCode.lowerCaseName == 'ambiguous_import')
          library.text.substring(
            diagnostic.offset,
            diagnostic.offset + diagnostic.length,
          ),
  };
  if (hidden.isNotEmpty) {
    library = GeneratedDocSample.of(sample, [
      for (final line in imports)
        if (line.contains(' as ') || line.contains(' show '))
          line
        else
          line.replaceFirst(';', ' hide ${hidden.join(', ')};'),
    ], assumptions)!;
    result = await analysis.resolve(
      p.join(scratch, '$name.own.dart'),
      library.text,
    );
  }
  String at(int offset) {
    final line = result.lineInfo.getLocation(offset).lineNumber;
    return switch (library.sampleLine(line)) {
      final index? => '${fence.shown}:${sample.line + index}',
      null => library.locate(line, name),
    };
  }

  final offsets = <int, int>{};
  for (var line = 1; line <= result.lineInfo.lineCount; line++) {
    if (library.sampleLine(line) case final index?) {
      offsets.putIfAbsent(
        index,
        () => result.lineInfo.getOffsetOfLine(line - 1),
      );
    }
  }
  final links = UnitLinks.of(result.unit, analysis.ids);
  return UnitReport(
    failures: [
      if (fence.nocheck == null) ...[
        ..._errors(
          result,
          at,
          current: (offset) =>
              library.sampleLine(
                result.lineInfo.getLocation(offset).lineNumber,
              ) !=
              null,
        ),
        if (own) ..._missingImports(result, library, at),
      ],
    ],
    views: {
      wholeView: SampleView.of([
        for (final (index, text) in sample.lines.indexed)
          (offset: offsets[index]!, text: text),
      ], links.links),
    },
  );
}

/// Analyzes [text], the Dart file at [path], which failures call [shown].
///
/// Of a demo ([area] is the folder it lies in), the declaration of `demo` and
/// the import that stages it are not shown.
Future<UnitReport> analyzeFile(
  String path,
  String text, {
  required SampleAnalysis analysis,
  required String shown,
  String? area,
}) async {
  final result = await analysis.resolve(path, text);
  final regions = SourceRegions.of(text);
  final links = UnitLinks.of(
    result.unit,
    analysis.ids,
    repo: p.normalize(path.substring(0, path.length - shown.length)),
  );
  final dropped = area == null
      ? const <SourceSpan>[]
      : [..._staging(result.unit)];
  final whole = regions.whole(links.links, dropped: dropped);
  return UnitReport(
    failures: [
      for (final (:line, :message) in regions.failures)
        '$shown:$line: $message',
      ..._errors(
        result,
        (offset) => '$shown:${result.lineInfo.getLocation(offset).lineNumber}',
      ),
    ],
    views: {
      wholeView: whole,
      if (area != null)
        codeView: regions.has('') ? regions.region('', links.links) : whole,
      for (final name in regions.names)
        regionView(name): regions.region(name, links.links),
    },
    uses: area == null ? const [] : links.uses(subject: area, without: dropped),
  );
}

/// The views of [text], a file that is not Dart.
UnitReport readFile(String text, {required String shown}) {
  final regions = SourceRegions.of(text);
  return UnitReport(
    failures: [
      for (final (:line, :message) in regions.failures)
        '$shown:$line: $message',
    ],
    views: {
      wholeView: regions.whole(const []),
      for (final name in regions.names)
        regionView(name): regions.region(name, const []),
    },
  );
}

/// The compile errors, and the uses of deprecated API where the Dart has to be
/// [current].
Iterable<String> _errors(
  ResolvedUnitResult result,
  String Function(int offset) at, {
  bool Function(int offset)? current,
}) sync* {
  for (final diagnostic in result.diagnostics) {
    final code = diagnostic.diagnosticCode;
    if (code.severity == DiagnosticSeverity.ERROR ||
        code.lowerCaseName == 'deprecated_member_use' &&
            (current?.call(diagnostic.offset) ?? true)) {
      yield '${at(diagnostic.offset)}: ${diagnostic.message} '
          '(${code.lowerCaseName})';
    }
  }
}

Iterable<SourceSpan> _staging(CompilationUnit unit) sync* {
  for (final directive in unit.directives) {
    if (directive is! ImportDirective) continue;
    final import = directive.libraryImport;
    final library = import?.importedLibrary?.uri;
    final own = unit.declaredFragment!.element.uri;
    if (library != null &&
        library.pathSegments.first == own.pathSegments.first &&
        import!.namespace.definedNames2.containsKey('Demo')) {
      yield (start: directive.offset, end: directive.end);
    }
  }
  for (final declaration in unit.declarations) {
    if (declaration is TopLevelVariableDeclaration &&
        declaration.variables.variables.any(
          (variable) => variable.name.lexeme == 'demo',
        )) {
      final first = declaration.beginToken;
      yield (
        start: (first.precedingComments ?? first).offset,
        end: declaration.end,
      );
    }
  }
}

Iterable<String> _missingImports(
  ResolvedUnitResult result,
  GeneratedDocSample library,
  String Function(int offset) at,
) {
  bool written(AstNode node) =>
      library.sampleLine(
        result.lineInfo.getLocation(node.offset).lineNumber,
      ) !=
      null;
  final program = result.unit.declarations.any(
    (declaration) =>
        declaration is FunctionDeclaration &&
        declaration.name.lexeme == 'main' &&
        written(declaration),
  );
  if (!program) return const [];
  final core = result.typeProvider.objectElement.library.exportNamespace;
  final visitor = _OutsideNames(result.libraryElement, core.definedNames2);
  for (final declaration in result.unit.declarations.where(written)) {
    declaration.accept(visitor);
  }
  final imports = [
    for (final directive in result.unit.directives.where(written))
      if (directive is ImportDirective) ?directive.libraryImport,
  ];
  bool brings(LibraryImport import, String name, {required bool prefixed}) =>
      prefixed
      ? import.prefix?.element.name == name
      : import.prefix == null &&
            import.namespace.definedNames2.containsKey(name);
  return {
    for (final (:name, :offset, :prefixed) in visitor.names)
      if (!imports.any((import) => brings(import, name, prefixed: prefixed)))
        '${at(offset)}: No import brings "$name". (missing_import)',
  };
}

final class _OutsideNames extends RecursiveAstVisitor<void> {
  _OutsideNames(this.library, this.core);

  final LibraryElement library;
  final Map<String, Element> core;
  final names = <({String name, int offset, bool prefixed})>[];

  void _add(String name, int offset, Element? element) {
    if (element is PrefixElement) {
      names.add((name: name, offset: offset, prefixed: true));
      return;
    }
    if (element == null ||
        element.enclosingElement is! LibraryElement ||
        element.library == null ||
        element.library == library ||
        core.containsKey(name)) {
      return;
    }
    names.add((name: name, offset: offset, prefixed: false));
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final qualified = switch (node.parent) {
      PrefixedIdentifier(:final identifier) => identifier == node,
      PropertyAccess(:final propertyName) => propertyName == node,
      MethodInvocation(:final methodName, :final target) =>
        methodName == node && target != null,
      _ => false,
    };
    if (!qualified) _add(node.name, node.offset, node.element);
  }

  @override
  void visitNamedType(NamedType node) {
    if (node.importPrefix case final prefix?) {
      _add(prefix.name.lexeme, prefix.offset, prefix.element);
    } else {
      _add(node.name.lexeme, node.name.offset, node.element);
    }
    super.visitNamedType(node);
  }
}
