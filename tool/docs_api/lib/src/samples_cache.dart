import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:docs_api/src/samples_analysis.dart';
import 'package:path/path.dart' as p;

/// The results of earlier runs, one file each, shared by the runs that work
/// at the same time.
final class SampleCache {
  /// The cache in the folder [directory].
  SampleCache(this.directory);

  /// The folder of the cache.
  final String directory;

  /// The folder of the analyzer's summaries.
  String get summaries => p.join(directory, 'summaries');

  String _path(String key) => p.join(directory, 'results', '$key.json');

  /// What [write] stored under [key], if anything.
  Map<String, Object?>? read(String key) {
    final file = File(_path(key));
    if (!file.existsSync()) return null;
    try {
      return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    } on FormatException {
      return null;
    }
  }

  /// Stores [value] under [key].
  void write(String key, Map<String, Object?> value) =>
      writeWhole(_path(key), jsonEncode(value));

  /// Deletes the results and summaries older than [age].
  void prune({Duration age = const Duration(days: 3)}) {
    final limit = DateTime.now().subtract(age);
    for (final name in const ['results', 'summaries']) {
      final folder = Directory(p.join(directory, name));
      if (!folder.existsSync()) continue;
      for (final entity in folder.listSync(recursive: true)) {
        if (entity is! File) continue;
        try {
          if (entity.statSync().modified.isBefore(limit)) entity.deleteSync();
        } on FileSystemException {
          continue;
        }
      }
    }
  }

  /// Runs [action] while at most [slots] runs, this one included, are at
  /// theirs, in any process; [onWait] is called when it cannot start at once.
  Future<T> inSlot<T>(
    int slots,
    Future<T> Function() action, {
    void Function()? onWait,
  }) async {
    Directory(directory).createSync(recursive: true);
    for (var waited = false; ; waited = true) {
      for (var slot = 0; slot < slots; slot++) {
        final file = await File(
          p.join(directory, 'slot$slot.lock'),
        ).open(mode: FileMode.append);
        try {
          await file.lock();
        } on FileSystemException {
          await file.close();
          continue;
        }
        try {
          return await action();
        } finally {
          await file.close();
        }
      }
      if (!waited) onWait?.call();
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }
}

/// Writes [text] to [path] so that no reader sees a part of it.
void writeWhole(String path, String text) {
  Directory(p.dirname(path)).createSync(recursive: true);
  final part = File('$path.$pid.part');
  part.writeAsStringSync(text);
  part.renameSync(path);
}

/// Digests of samples and of the code they are resolved against.
final class SampleDigests {
  /// Digests for the samples resolved with [_packages] in the checkout at
  /// [repo], where [_tool] is the source of the tool itself. [_common] are the
  /// packages every run has; the others come with the files a run shows, and
  /// count only for the samples that reach them.
  SampleDigests(this._packages, this._common, this._tool, {required this.repo});

  final SamplePackages _packages;
  final SamplePackages _common;
  final String _tool;

  /// The root of the checkout.
  final String repo;

  final _contents = <String, String?>{};

  static final _directive = RegExp(
    r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );

  late final String _shared = _digest([
    _tool,
    _common.config,
    Platform.version,
    for (final name in _packages.documented)
      ..._librariesOf(_packages.byName[name]!.lib),
  ]);

  Iterable<String> _librariesOf(String lib) sync* {
    final files = [
      for (final entity in Directory(lib).listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart')) entity.path,
    ];
    files.sort();
    for (final file in files) {
      yield file;
      yield File(file).readAsStringSync();
    }
  }

  static String _digest(Iterable<String> parts) {
    final sink = _DigestSink();
    final input = sha1.startChunkedConversion(sink);
    for (final part in parts) {
      final bytes = utf8.encode(part);
      input.add(utf8.encode('${bytes.length}:'));
      input.add(bytes);
    }
    input.close();
    return sink.value.toString();
  }

  /// The digest of [parts] and of everything the Dart [text] at [path]
  /// resolves against: the packages, and the files it and [parts] import from
  /// packages of the checkout that are not documented.
  String of(String path, String text, {List<String> parts = const []}) {
    final files = <String, String>{};
    var isCommon = !_otherRoots.any((root) => p.isWithin(root, path));
    void follow(String from, String source) {
      for (final directive in _directive.allMatches(source)) {
        final uri = Uri.tryParse(directive[1]!);
        if (uri case Uri(scheme: 'package', pathSegments: [final name, ...])) {
          isCommon = isCommon && _common.byName.containsKey(name);
        }
        final file = switch (uri) {
          Uri(scheme: 'package') => _packages.fileOf(uri),
          Uri(scheme: '') => p.normalize(p.join(p.dirname(from), uri.path)),
          _ => null,
        };
        if (file == null || !p.isWithin(repo, file)) continue;
        if (files.containsKey(file) || _isDocumented(file)) continue;
        final read = _contents.putIfAbsent(
          file,
          () => File(file).existsSync() ? File(file).readAsStringSync() : null,
        );
        files[file] = read ?? '';
        follow(file, read ?? '');
      }
    }

    follow(path, text);
    follow(path, parts.join('\n'));
    return _digest([
      _shared,
      path,
      text,
      ...parts,
      for (final MapEntry(:key, :value) in files.entries) ...[key, value],
      if (!isCommon) _packages.config,
    ]);
  }

  late final List<String> _otherRoots = [
    for (final MapEntry(key: name, value: package) in _packages.byName.entries)
      if (!_common.byName.containsKey(name)) package.root,
  ];

  bool _isDocumented(String file) => _packages.documented.any(
    (name) => p.isWithin(_packages.byName[name]!.lib, file),
  );
}

final class _DigestSink implements Sink<Digest> {
  late final Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
