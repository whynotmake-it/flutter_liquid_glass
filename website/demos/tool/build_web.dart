// Builds the live demos into website/public/live, for the site to serve from
// /live/.
//
//   dart run tool/build_web.dart
//
//   --strict      fails on a demo that does not compile, which is left out
//                 and named otherwise
//   --wimp        copies the engine that runs real glass, once embed.js
//                 turns it on
//   --test-page   copies web/index.html too, a page of every demo

import 'dart:io';

import 'package:path/path.dart' as p;

import 'registry.dart';
import 'src/demos.dart';

/// What the site never loads of a build: the page of its own, the variants of
/// the engine embed.js does not ask for, and what only native glass reads.
final _left = [
  RegExp(r'\.symbols$'),
  RegExp(r'\.map$'),
  RegExp('^flutter_service_worker.js'),
  RegExp(r'^flutter\.js$'),
  RegExp(r'^(manifest|version)\.json$'),
  RegExp('^icons/'),
  RegExp('^canvaskit/(chromium|webparagraph)/'),
  RegExp('^assets/NOTICES'),
  RegExp('^assets/shaders/ink_sparkle.frag'),
  RegExp('/build/shaderbundles/'),
  RegExp('/apple_liquid_glass_example/assets/video/'),
];

Future<void> main(List<String> arguments) async {
  final broken = brokenDemos();
  for (final MapEntry(key: id, value: error) in broken.entries) {
    stderr.writeln('left out $id: $error');
  }
  if (broken.isNotEmpty && arguments.contains('--strict')) {
    exitCode = 1;
    return;
  }
  final count = writeRegistry(without: broken.keys);
  final build = p.join(root, 'build', 'web');
  final watch = Stopwatch()..start();
  final run = await Process.start(
    p.join(root, 'tool', 'slot.sh'),
    [
      ...['web', '1', 'flutter', 'build', 'web', '--no-pub'],
      ...['-t', 'lib/main_web.dart', '--wasm', '--release'],
      ...['--no-web-resources-cdn', '--no-source-maps'],
    ],
    workingDirectory: root,
    mode: ProcessStartMode.inheritStdio,
  );
  if (await run.exitCode != 0) {
    exitCode = 1;
    return;
  }

  final isWimpCopied = arguments.contains('--wimp');
  final isPageCopied = arguments.contains('--test-page');
  bool isLeft(String file) =>
      _left.any((pattern) => pattern.hasMatch(file)) ||
      file == 'index.html' && !isPageCopied ||
      file.startsWith('canvaskit/wimp.') && !isWimpCopied;

  final fresh = Directory(p.join(site, 'public', 'live.$pid'));
  final sizes = <String, (int, int)>{};
  for (final file in Directory(build).listSync(recursive: true)) {
    final name = p.relative(file.path, from: build);
    if (file is! File || isLeft(name)) continue;
    final bytes = file.readAsBytesSync();
    File(p.join(fresh.path, name))
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    sizes[name] = (bytes.length, gzip.encode(bytes).length);
  }
  if (isPageCopied) {
    File(
      p.join(site, 'src', 'generated', 'demos.json'),
    ).copySync(p.join(fresh.path, 'demos.json'));
  }
  final live = Directory(p.join(site, 'public', 'live'));
  if (live.existsSync()) live.deleteSync(recursive: true);
  fresh.renameSync(live.path);

  final largest = sizes.entries.toList()
    ..sort((a, b) => b.value.$2.compareTo(a.value.$2));
  for (final MapEntry(key: name, value: (raw, zipped)) in largest) {
    if (raw < 4096) continue;
    stdout.writeln('${_kb(raw)} ${_kb(zipped)}  $name');
  }
  final raw = sizes.values.fold(0, (sum, size) => sum + size.$1);
  final zipped = sizes.values.fold(0, (sum, size) => sum + size.$2);
  stdout.writeln(
    '${_kb(raw)} ${_kb(zipped)}  all ${sizes.length} files (raw, gzip), '
    '$count demos in ${watch.elapsed.inSeconds} s',
  );
}

String _kb(int bytes) => '${(bytes / 1024).round()} KB'.padLeft(9);
