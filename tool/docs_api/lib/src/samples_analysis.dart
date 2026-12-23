import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:analyzer/src/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/src/dart/analysis/byte_store.dart';
import 'package:analyzer/src/dart/analysis/file_byte_store.dart';
import 'package:api_listing/src/package.dart';
import 'package:docs_api/src/ids.dart';
import 'package:path/path.dart' as p;

/// The package config every sample resolves with: the demo package's, and
/// what the configs of the other packages add to it.
final class SamplePackages {
  SamplePackages._(this.byName, this._entries);

  /// Reads the configs of the packages rooted at [roots]; of two packages of
  /// one name the first counts.
  factory SamplePackages.read(Iterable<String> roots) {
    final byName = <String, Package>{};
    final entries = <String, Map<String, Object?>>{};
    for (final root in roots) {
      final file = File(p.join(root, '.dart_tool', 'package_config.json'));
      if (!file.existsSync()) {
        throw StateError('${file.path} is missing; run pub get in $root.');
      }
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final packages = packageConfig(Directory(root));
      for (final entry in json['packages']! as List<Object?>) {
        final package = entry! as Map<String, Object?>;
        final name = package['name']! as String;
        if (byName.containsKey(name)) continue;
        byName[name] = packages[name]!;
        entries[name] = {
          ...package,
          'rootUri': Uri.directory(packages[name]!.root).toString(),
        };
      }
    }
    return SamplePackages._(byName, entries);
  }

  /// The packages by name.
  final Map<String, Package> byName;

  final Map<String, Map<String, Object?>> _entries;

  /// The merged `package_config.json`.
  late final String config = jsonEncode({
    'configVersion': 2,
    'packages': [..._entries.values],
  });

  /// The documented packages the config has.
  List<String> get documented => [
    for (final name in documentedPackages)
      if (byName.containsKey(name)) name,
  ];

  /// The file a `package:` [uri] names; null where the config lacks its
  /// package.
  String? fileOf(Uri uri) {
    final lib = byName[uri.pathSegments.first]?.lib;
    return lib == null ? null : p.joinAll([lib, ...uri.pathSegments.skip(1)]);
  }
}

/// One analysis context in which every sample of a run resolves.
final class SampleAnalysis {
  SampleAnalysis._(this._collection, this._files, this._store, this.ids);

  /// Opens the context at [scratch], a folder of the demo package that need
  /// not exist: the samples are files of it in memory only. What the analyzer
  /// works out about the packages is kept in [summaries]. The packages in the
  /// checkout at [repo] have no page but on this site.
  static Future<SampleAnalysis> open({
    required SamplePackages packages,
    required String scratch,
    required String summaries,
    required String repo,
  }) async {
    Directory(summaries).createSync(recursive: true);
    final files = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE);
    void add(String path, String text) =>
        files.setOverlay(path, content: text, modificationStamp: 0);
    final config = p.join(scratch, 'package_config.json');
    final options = p.join(scratch, 'analysis_options.yaml');
    final anchor = p.join(scratch, 'anchor.dart');
    add(config, packages.config);
    add(options, '');
    add(anchor, '');
    final store = FileByteStore(summaries);
    final collection = AnalysisContextCollectionImpl(
      includedPaths: [anchor],
      optionsFile: options,
      packageConfigFile: config,
      resourceProvider: files,
      byteStore: MemoryCachingByteStore(store, 64 << 20),
      sdkPath: dartSdk(packages.byName),
    );
    final session = collection.contexts.single.currentSession;
    final documented = packages.documented;
    final ids = await SymbolIds.load(
      session,
      {
        for (final MapEntry(key: name, value: package)
            in packages.byName.entries)
          if (documented.contains(name) || !p.isWithin(repo, package.root))
            name: package,
      },
      documented: documented,
    );
    return SampleAnalysis._(collection, files, store, ids);
  }

  final AnalysisContextCollectionImpl _collection;
  final OverlayResourceProvider _files;
  final FileByteStore _store;

  /// The ids of what the documented packages export.
  final SymbolIds ids;

  AnalysisSession get _session => _collection.contexts.single.currentSession;

  /// Resolves [text] as the file at [path], whatever the disk has there.
  Future<ResolvedUnitResult> resolve(String path, String text) async {
    _files.setOverlay(path, content: text, modificationStamp: 0);
    final result = await _session.getResolvedUnit(path);
    if (result is! ResolvedUnitResult) {
      throw StateError('$path was not analyzed: $result');
    }
    return result;
  }

  /// Ends the analysis and waits for the summaries to reach the disk.
  Future<void> close() async {
    await _collection.dispose();
    await _store.flush();
  }
}
