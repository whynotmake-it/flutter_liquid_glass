import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/element/element.dart';

import 'package:api_listing/src/listing.dart';
import 'package:api_listing/src/package.dart';

/// The names one library exports, as a section of a names snapshot holds
/// them: `library` is its uri, `source` the package and version it was
/// resolved at (`motor 1.1.0`, or `Flutter 3.50.3` for a package of the
/// Flutter checkout), and `names` its public top-level names, sorted.
typedef NameSection = ({String library, String source, List<String> names});

/// The public top-level names each of [libraries], `package:` uris, exports,
/// resolved in the packages of [root]'s `.dart_tool/package_config.json`.
///
/// The source of a library of the Flutter checkout that resolved [root] is
/// Flutter's version; of any other, its package's name and the `version` of
/// its pubspec, `0.0.0` without one, as pub reads it.
Future<List<NameSection>> exportedNames(
  Directory root,
  List<String> libraries,
) async {
  final packages = packageConfig(root);
  final flutter = flutterRoot(packages);
  final path = root.absolute.path;
  final collection = AnalysisContextCollection(
    includedPaths: [path],
    sdkPath: dartSdk(packages),
  );
  try {
    final session = collection.contextFor(path).currentSession;
    return [
      for (final uri in libraries)
        (
          library: uri,
          source: _source(uri, packages, flutter),
          names: [
            for (final element in exportedElements(
              await _library(session, uri),
            ))
              element.name!,
          ],
        ),
    ];
  } finally {
    await collection.dispose();
  }
}

/// The text of a names snapshot of [libraries], `package:` uris: one
/// section per library, headed `# <uri> (<source>)` (see [NameSection]), its
/// names one per line.
///
/// It resolves them in a temporary Flutter project, deleted after, with the
/// `flutter pub get` of the Flutter checkout [flutterRoot], [offline] from
/// the pub cache alone. The project depends on [packages], each by name to
/// its dependency as a pubspec writes it (a pinned version, `1.1.0`, or
/// `{path: <dir>}`), and on each package of the checkout a library names
/// that [packages] does not.
Future<String> listNeighbourNames(
  List<String> libraries, {
  required Map<String, String> packages,
  required String flutterRoot,
  bool offline = false,
}) async {
  final dependencies = {...packages};
  for (final uri in libraries) {
    final name = _packageOf(uri);
    if (dependencies.containsKey(name)) continue;
    if (!Directory('$flutterRoot/packages/$name').existsSync()) {
      throw ArgumentError.value(
        uri,
        'libraries',
        'names a package that is neither in packages nor in $flutterRoot',
      );
    }
    dependencies[name] = '{sdk: flutter}';
  }
  final names = dependencies.keys.toList();
  names.sort();
  final project = Directory.systemTemp.createTempSync('neighbour_names_');
  try {
    File('${project.path}/pubspec.yaml').writeAsStringSync(
      [
        'name: neighbour_names',
        'publish_to: none',
        'environment:',
        '  sdk: ^3.0.0',
        'dependencies:',
        for (final name in names) '  $name: ${dependencies[name]}',
      ].map((line) => '$line\n').join(),
    );
    final windows = Platform.isWindows;
    final result = await Process.run(
      '$flutterRoot/bin/flutter${windows ? '.bat' : ''}',
      ['pub', 'get', if (offline) '--offline'],
      workingDirectory: project.path,
      runInShell: windows,
    );
    if (result.exitCode != 0) {
      throw StateError(
        'flutter pub get failed in ${project.path}:\n'
        '${result.stdout}${result.stderr}',
      );
    }
    return writeNameSections(await exportedNames(project, libraries));
  } finally {
    project.deleteSync(recursive: true);
  }
}

/// The text of a names snapshot of [sections], as [listNeighbourNames]
/// writes it.
String writeNameSections(List<NameSection> sections) => [
  for (final section in sections)
    [
      '# ${section.library} (${section.source})',
      ...section.names,
    ].map((line) => '$line\n').join(),
].join('\n');

/// The sections of [text], a names snapshot [writeNameSections] wrote.
List<NameSection> readNameSections(String text) {
  final sections = <NameSection>[];
  for (final line in const LineSplitter().convert(text)) {
    if (line.trim().isEmpty) continue;
    if (_header.firstMatch(line) case final match?) {
      sections.add((
        library: match.group(1)!,
        source: match.group(2)!,
        names: [],
      ));
    } else if (sections.isEmpty) {
      throw FormatException('A name before any section', line);
    } else {
      sections.last.names.add(line.trim());
    }
  }
  return sections;
}

final _header = RegExp(r'^# (\S+) \((.+)\)$');

String _packageOf(String library) {
  final uri = Uri.parse(library);
  if (!uri.isScheme('package') || uri.pathSegments.length < 2) {
    throw ArgumentError.value(library, 'libraries', 'is not a package: uri');
  }
  return uri.pathSegments.first;
}

Future<LibraryElement> _library(AnalysisSession session, String uri) async {
  final result = await session.getLibraryByUri(uri);
  if (result is! LibraryElementResult) {
    throw StateError('Cannot resolve $uri: $result');
  }
  return result.element;
}

String _source(
  String library,
  Map<String, Package> packages,
  String? flutter,
) {
  final name = _packageOf(library);
  final package = packages[name];
  if (package == null) {
    throw ArgumentError.value(
      library,
      'libraries',
      'names no resolved package',
    );
  }
  if (flutter != null &&
      samePath(Directory(package.root).parent.path, '$flutter/packages')) {
    return 'Flutter ${_flutterVersion(flutter)}';
  }
  final pubspec = File('${package.root}/pubspec.yaml');
  final version = pubspec.existsSync()
      ? _version.firstMatch(pubspec.readAsStringSync())?.group(1)
      : null;
  return '$name ${version ?? '0.0.0'}';
}

final _version = RegExp(
  r'''^version:\s*["']?([^\s"'#]+)''',
  multiLine: true,
);

String _flutterVersion(String root) {
  final file = File('$root/bin/cache/flutter.version.json');
  if (file.existsSync()) {
    if (jsonDecode(file.readAsStringSync()) case {
      'frameworkVersion': final String version,
    }) {
      return version;
    }
  }
  final legacy = File('$root/version');
  if (legacy.existsSync()) return legacy.readAsStringSync().trim();
  throw StateError('The Flutter checkout $root names no version.');
}
