import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// The demos package, from the script a tool runs as.
final String root = p.dirname(p.dirname(Platform.script.toFilePath()));

/// The website the media and the web build go to.
final String site = p.dirname(root);

const package = 'glass_docs_demos';

String demoFile(String id) => p.join(root, 'lib', 'demos', '$id.dart');

String scriptFile(String id) => p.join(root, 'record', '$id.dart');

/// Every demo's id, sorted: the files of lib/demos that name a `demo`. A file
/// whose name starts with an underscore is a part several demos share.
List<String> allDemos() {
  final folder = Directory(p.join(root, 'lib', 'demos'));
  final declared = RegExp('^(const|final) demo = ', multiLine: true);
  return [
    for (final file in folder.listSync(recursive: true).whereType<File>())
      if (p.extension(file.path) == '.dart' &&
          !p.basename(file.path).startsWith('_') &&
          declared.hasMatch(file.readAsStringSync()))
        p.withoutExtension(p.relative(file.path, from: folder.path)),
  ]..sort();
}

/// How early visitors come by a demo: 0 on the home page, 1 in the gallery, 2
/// first on another page, 3 later on one. The rest are on no page.
Map<String, int> visitorRanks() {
  final ids = allDemos().toSet();
  final ranks = <String, int>{};
  void read(String folder, int Function(int place) rank) {
    final pages = Directory(p.join(site, 'src', folder));
    for (final file in pages.listSync(recursive: true).whereType<File>()) {
      if (!const ['.mdx', '.astro'].contains(p.extension(file.path))) continue;
      final named = {
        for (final match in _quoted.allMatches(file.readAsStringSync()))
          for (final id in [
            match[1]!,
            'apps/${match[1]!.replaceAll('-', '_')}',
          ])
            if (ids.contains(id)) id,
      };
      for (final (place, id) in named.indexed) {
        final other = ranks[id];
        final own = rank(place);
        if (other == null || own < other) ranks[id] = own;
      }
    }
  }

  read(p.join('components', 'home'), (_) => 0);
  read(p.join('content', 'docs', 'gallery'), (_) => 1);
  read(p.join('content', 'docs'), (place) => place == 0 ? 2 : 3);
  return ranks;
}

final _quoted = RegExp('''['"]([a-z0-9_/-]+)['"]''');

final _imports = RegExp(
  "^(?:import|export|part) '([^']+)'",
  multiLine: true,
);

/// [files] and everything of this package they import, with its text.
Map<String, String> _withImports(Iterable<String> files) {
  final seen = <String, String>{};
  void visit(String file) {
    if (seen.containsKey(file) || !File(file).existsSync()) return;
    final text = seen[file] = File(file).readAsStringSync();
    for (final match in _imports.allMatches(text)) {
      final uri = match[1]!;
      if (uri.startsWith('package:$package/')) {
        visit(p.join(root, 'lib', uri.substring('package:$package/'.length)));
      } else if (!uri.contains(':')) {
        visit(p.normalize(p.join(p.dirname(file), uri)));
      }
    }
  }

  files.forEach(visit);
  return seen;
}

/// [files] that exist and everything of this package they import.
Iterable<String> filesOf(Iterable<String> files) => _withImports(files).keys;

/// When [files] or something of this package they import last changed.
DateTime lastChange(Iterable<String> files) =>
    filesOf(files)
        .map((file) => File(file).lastModifiedSync())
        .reduce((a, b) => a.isAfter(b) ? a : b);

/// The digest of [files] and of everything of this package they import.
String digestOf(Iterable<String> files, {String salt = ''}) {
  final read = _withImports(files);
  final names = read.keys.toList()..sort();
  return _join([
    salt,
    for (final name in names) '${sha1.convert(utf8.encode(read[name]!))}',
  ]);
}

/// The demos that do not compile, with the first error of each.
Map<String, String> brokenDemos() {
  final run = Process.runSync('dart', [
    ...['analyze', '--format', 'machine', 'lib/demos'],
  ], workingDirectory: root);
  final errors = <String, String>{};
  for (final line in const LineSplitter().convert('${run.stdout}')) {
    if (!line.startsWith('ERROR|')) continue;
    final fields = line.split('|');
    errors.putIfAbsent(fields[3], () => '${fields[4]}: ${fields.last}');
  }
  if (errors.isEmpty) return const {};
  return {
    for (final id in allDemos())
      if (_withImports([
            demoFile(id),
          ]).keys.where(errors.containsKey).firstOrNull
          case final file?)
        id: '${p.relative(file, from: root)}:${errors[file]}',
  };
}

/// The digest of every file under [folders].
String digestOfFolders(Iterable<String> folders) {
  final files = [
    for (final folder in folders)
      ...Directory(folder).listSync(recursive: true).whereType<File>(),
  ]..sort((a, b) => a.path.compareTo(b.path));
  return _join([
    for (final file in files) '${sha1.convert(file.readAsBytesSync())}',
  ]);
}

String _join(List<String> digests) =>
    '${sha1.convert(utf8.encode(digests.join('\n')))}'.substring(0, 16);

/// Writes [content] to [path] at once, so that nobody reads half of it.
void writeWhole(String path, String content) {
  File(path).parent.createSync(recursive: true);
  File('$path.$pid')
    ..writeAsStringSync(content)
    ..renameSync(path);
}
