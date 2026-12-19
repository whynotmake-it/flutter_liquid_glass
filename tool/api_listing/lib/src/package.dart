import 'dart:convert';
import 'dart:io';

/// A package of a resolved package config: its root and its `lib/`, as
/// absolute paths without a trailing separator.
typedef Package = ({String root, String lib});

/// The packages of [root]'s `.dart_tool/package_config.json` by name, with
/// the name of the package rooted at [root].
({String own, Map<String, Package> packages}) resolvedPackage(Directory root) {
  final packages = packageConfig(root);
  final own = packages.entries
      .firstWhere(
        (entry) => samePath(entry.value.root, root.absolute.path),
        orElse: () => throw StateError(
          'No package of ${root.path}/.dart_tool/package_config.json is '
          'rooted at ${root.path}; run pub get there.',
        ),
      )
      .key;
  return (own: own, packages: packages);
}

/// The packages of [root]'s `.dart_tool/package_config.json` by name.
Map<String, Package> packageConfig(Directory root) {
  final file = File.fromUri(
    root.absolute.uri.resolve('.dart_tool/package_config.json'),
  );
  if (!file.existsSync()) {
    throw StateError('${file.path} is missing; run pub get in ${root.path}.');
  }
  final packages = <String, Package>{};
  if (jsonDecode(file.readAsStringSync()) case {
    'packages': final List<Object?> entries,
  }) {
    for (final entry in entries) {
      if (entry case {
        'name': final String name,
        'rootUri': final String rootUri,
      }) {
        final packageRoot = file.uri.resolve(
          rootUri.endsWith('/') ? rootUri : '$rootUri/',
        );
        final packageUri = switch (entry['packageUri']) {
          final String uri => uri,
          _ => 'lib/',
        };
        packages[name] = (
          root: _path(packageRoot),
          lib: _path(packageRoot.resolve(packageUri)),
        );
      }
    }
  }
  return packages;
}

String _path(Uri directory) {
  final path = directory.normalizePath().toFilePath();
  return path.length > 1 && path.endsWith('/')
      ? path.substring(0, path.length - 1)
      : path;
}

/// Whether [a] and [b] name the same directory.
bool samePath(String a, String b) =>
    Directory(a).absolute.uri.normalizePath() ==
    Directory(b).absolute.uri.normalizePath();

/// The Dart SDK of the Flutter checkout that resolved [packages], else of
/// `FLUTTER_ROOT`.
///
/// Under `flutter test` the running executable is the Flutter tester, not the
/// Dart VM, so the analyzer cannot find the SDK by itself.
String? dartSdk(Map<String, Package> packages) {
  final root = flutterRoot(packages);
  return root == null ? null : '$root/bin/cache/dart-sdk';
}

/// The Flutter checkout that resolved [packages]' `flutter`, else
/// `FLUTTER_ROOT`, as an absolute path; null when neither is a checkout with
/// its Dart SDK downloaded. A package can resolve `flutter` to a stand-in
/// outside any checkout, as this tool's fixtures do.
String? flutterRoot(Map<String, Package> packages) {
  final roots = [
    if (packages['flutter'] case final flutter?)
      Directory(flutter.root).parent.parent.path,
    if (Platform.environment['FLUTTER_ROOT'] case final root?) root,
  ];
  for (final root in roots) {
    if (Directory('$root/bin/cache/dart-sdk').existsSync()) {
      return Directory(root).absolute.path;
    }
  }
  return null;
}

/// The Flutter checkout that resolved the package rooted at [root], else
/// `FLUTTER_ROOT`; null when neither is a checkout.
String? flutterRootOf(Directory root) => flutterRoot(packageConfig(root));

/// The Dart files under [lib] outside `src/`, as paths relative to [lib],
/// sorted.
List<String> publicLibraries(String lib) {
  final dir = Directory(lib);
  if (!dir.existsSync()) return const [];
  final base = dir.absolute.uri;
  final paths = [
    for (final entity in dir.listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart'))
        Uri.decodeComponent(
          entity.absolute.uri.path.substring(base.path.length),
        ),
  ].where((path) => !path.startsWith('src/')).toList();
  paths.sort();
  return paths;
}
