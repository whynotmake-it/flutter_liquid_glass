/// The public names of the packages an app has, read from their library files
/// and sources.
library;

import 'dart:io';

import 'package:apple_liquid_glass/src/docs/dart_source.dart';

/// A public name: the library an app imports for it and the declaration
/// behind it.
class PublicName({
  /// The library, as a `package:` address.
  required final String import,

  /// The file that declares it.
  required final File file,

  /// What the file says of it.
  required final Declaration declaration,
}) {
  /// Names what [declaration] declares.
  this;

  /// The name itself.
  String get name => declaration.name;
}

/// The public API of the packages at [roots], by package name.
class PublicApi(
  /// The folder of each package, the one that holds its `lib/`.
  final Map<String, Directory> roots,
) {
  /// Reads the packages at [roots] as they are asked about.
  this;

  final _sources = <String, String>{};
  final _declarations = <String, List<Declaration>>{};
  final _exported = <String, Map<String, File>>{};

  late final Map<String, (String, File)> _places = _readPlaces();

  /// Every public name of the packages.
  Iterable<String> get names => _places.keys;

  /// Every public name with its declaration.
  late final List<PublicName> all = [for (final name in names) ?find(name)];

  /// What [name] stands for, null where no library exports it.
  PublicName? find(String name) {
    final place = _places[name];
    if (place == null) return null;
    final (import, library) = place;
    for (final file in _filesOf(library)) {
      for (final declaration in _declarationsOf(file)) {
        if (declaration.name == name) {
          return PublicName(
            import: import,
            file: file,
            declaration: declaration,
          );
        }
      }
    }
    return null;
  }

  /// The members an app sees on [type]: its own, and those of the private
  /// supertypes behind it. A member that overrides another and says nothing
  /// of its own is left out.
  List<Declaration> membersOf(PublicName type) {
    final members = <String, Declaration>{};
    void add(Declaration declaration, {required bool isOwn}) {
      for (final member in declaration.members) {
        final isHidden =
            !member.isPublic ||
            member.overrides && member.doc.isEmpty ||
            !isOwn && member.kind == .constructor;
        if (isHidden) continue;
        members.putIfAbsent('${member.kind.name} ${member.name}', () => member);
      }
      for (final name in declaration.supertypes) {
        if (!name.startsWith('_')) continue;
        if (_private(name, type.file) case final parent?) {
          add(parent, isOwn: false);
        }
      }
    }

    add(type.declaration, isOwn: true);
    return [...members.values];
  }

  /// The public types that extend, implement or mix in the type [name].
  List<String> subtypesOf(String name) => [
    for (final other in all)
      if (other.declaration.supertypes.contains(name) ||
          other.declaration.interfaces.contains(name))
        other.name,
  ];

  /// The field [name] of [type] or of its supertypes in these packages, whose
  /// type and doc a parameter that sets it takes.
  Declaration? fieldOf(Declaration type, String name, File from) {
    for (final member in type.members) {
      if (member.kind != .field) continue;
      if (member.name == name || member.name == '_$name') return member;
    }
    for (final parent in type.supertypes) {
      final (declaration, file) = parent.startsWith('_')
          ? (_private(parent, from), from)
          : switch (find(parent)) {
              final found? => (found.declaration, found.file),
              null => (null, from),
            };
      if (declaration == null) continue;
      if (fieldOf(declaration, name, file) case final found?) return found;
    }
    return null;
  }

  Declaration? _private(String name, File from) {
    for (final file in _filesOf(_libraryOf(from))) {
      for (final declaration in _declarationsOf(file)) {
        if (declaration.name == name) return declaration;
      }
    }
    return null;
  }

  File _libraryOf(File file) {
    final library = _partOf.firstMatch(_read(file))?.group(1);
    if (library == null) return file;
    return _resolve(library, file) ?? file;
  }

  static final _partOf = RegExp("^part of '([^']+)';", multiLine: true);

  /// The file [uri] names where [from] writes it, null outside the packages
  /// at [roots].
  File? _resolve(String uri, File from) {
    if (!uri.contains(':')) return File.fromUri(from.uri.resolve(uri));
    final [scheme, path] = uri.split(':');
    final slash = path.indexOf('/');
    if (scheme != 'package') return null;
    final root = roots[path.substring(0, slash)];
    if (root == null) return null;
    return File.fromUri(root.uri.resolve('lib${path.substring(slash)}'));
  }

  Iterable<File> _filesOf(File library) sync* {
    yield library;
    for (final part in partsOf(_read(library))) {
      if (_resolve(part, library) case final file?) yield file;
    }
  }

  String _read(File file) =>
      _sources[file.path] ??= file.existsSync() ? file.readAsStringSync() : '';

  List<Declaration> _declarationsOf(File file) =>
      _declarations[file.path] ??= readDeclarations(_read(file));

  /// Each name with the library an app most likely imports it from: the
  /// package's own, then the ones nearest to it.
  Map<String, (String, File)> _readPlaces() {
    final places = <String, (String, File)>{};
    for (final MapEntry(key: package, value: root) in roots.entries) {
      final lib = root.uri.resolve('lib/');
      int distanceOf(String library) => library == '$package.dart'
          ? 0
          : library.split('/').length * 2 - (library == 'motion.dart' ? 1 : 0);
      final libraries =
          [
            for (final entry in Directory.fromUri(
              lib,
            ).listSync(recursive: true))
              if (entry is File && entry.path.endsWith('.dart'))
                entry.uri.path.substring(lib.path.length),
          ].where((path) => !path.startsWith('src/')).toList()..sort((a, b) {
            final order = distanceOf(a).compareTo(distanceOf(b));
            return order == 0 ? a.compareTo(b) : order;
          });
      for (final library in libraries) {
        final names = _namesOf(File.fromUri(lib.resolve(library)));
        for (final MapEntry(key: name, value: file) in names.entries) {
          places.putIfAbsent(name, () => ('package:$package/$library', file));
        }
      }
    }
    return places;
  }

  /// The names [library] exports from the packages at [roots], each with the
  /// file that declares it.
  Map<String, File> _namesOf(File library) {
    if (_exported[library.path] case final names?) return names;
    final names = _exported[library.path] = <String, File>{};
    for (final (uri, shown) in exportsOf(_read(library))) {
      final file = _resolve(uri, library);
      if (file == null) continue;
      final behind = _namesOf(file);
      for (final name in shown ?? behind.keys) {
        names[name] = behind[name] ?? file;
      }
    }
    return names;
  }
}
