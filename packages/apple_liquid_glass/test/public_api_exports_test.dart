import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/api_listing.dart';

void main() {
  test('each library exports the types its own signatures name, and the '
      'subtypes of a sealed one', () {
    final declarations = readApiListing(
      File('test/api/public_api.txt').readAsStringSync(),
    );
    final rendererNames = File(
      '../liquid_glass_renderer/test/api/public_names.txt',
    ).readAsLinesSync().toSet();

    bool isRendererBlock(ListedDeclaration declaration) =>
        declaration.header.startsWith('re-exported from');

    final full = {
      for (final declaration in declarations)
        if (!declaration.byReference && !isRendererBlock(declaration))
          if (declaration.declares case final name?) name: declaration,
    };
    final types = {
      ...rendererNames,
      for (final declaration in full.values)
        if (_typeKinds.contains(declaration.kind)) declaration.name!,
    };
    final exported = <String, Set<String>>{};
    for (final declaration in declarations) {
      final names = exported[declaration.library] ??= {};
      if (isRendererBlock(declaration)) {
        names.addAll(declaration.lines.map((line) => line.trim()));
      } else if (declaration.declares case final name?) {
        names.add(name);
      }
    }

    final sealed = <String>{};
    final subtypes = <String, Set<String>>{};
    for (final declaration in [
      ...readApiListing(
        File(
          '../liquid_glass_renderer/test/api/public_api.txt',
        ).readAsStringSync(),
      ),
      ...declarations,
    ]) {
      final name = declaration.name;
      if (declaration.byReference || name == null) continue;
      if (declaration.header.startsWith('sealed ')) sealed.add(name);
      final supertypes = [
        ?declaration.superclass,
        ...?_implements
            .firstMatch(declaration.header)
            ?.group(1)
            ?.split(',')
            .map((type) => type.trim().split('<').first),
      ];
      for (final supertype in supertypes) {
        (subtypes[supertype] ??= {}).add(name);
      }
    }

    final word = RegExp(r'\b[A-Z]\w*');
    final missing = <String>[];
    for (final MapEntry(key: library, value: names) in exported.entries) {
      if (library == _umbrella) continue;
      final namedBy = <String, Set<String>>{};
      for (final name in names.difference(_reexportedBy(library))) {
        final declaration = full[name];
        if (declaration == null) continue;
        for (final line in [declaration.header, ...declaration.lines]) {
          if (line.trimLeft().startsWith('overrides:')) continue;
          for (final match in word.allMatches(line)) {
            final type = match.group(0)!;
            if (types.contains(type) && !names.contains(type)) {
              (namedBy[type] ??= {}).add(name);
            }
          }
        }
      }
      final pending = [...names, ...namedBy.keys];
      while (pending.isNotEmpty) {
        final type = pending.removeLast();
        if (!sealed.contains(type)) continue;
        for (final subtype in subtypes[type] ?? const <String>{}) {
          if (names.contains(subtype) ||
              namedBy.containsKey(subtype) ||
              (full[subtype]?.library.endsWith('/testing.dart') ?? false)) {
            continue;
          }
          namedBy[subtype] = {'$type, which is sealed'};
          pending.add(subtype);
        }
      }
      for (final type in namedBy.keys.toList()..sort()) {
        missing.add('$library: $type, named by ${namedBy[type]!.join(', ')}');
      }
    }
    if (missing.isNotEmpty) {
      fail(
        "A package that builds on one layer imports that layer's library "
        'alone: the src file whose signature names a type of this package or '
        'of the renderer re-exports it, and its library shows it. Missing:\n'
        '${missing.join('\n')}',
      );
    }
  });
}

/// The umbrella declares nothing: each name it exports is held by the
/// library that declares it or re-exports it, and the umbrella shows only
/// the app's part of motion.dart, not what those names name in turn.
const _umbrella = 'package:apple_liquid_glass/apple_liquid_glass.dart';

const _typeKinds = {'class', 'mixin', 'enum', 'extension type', 'typedef'};

/// The names the src files of [library] re-export from a public library:
/// a type its signatures name that another library declares, which its own
/// signatures, not this library's, answer for.
Set<String> _reexportedBy(String library) {
  final path = library.substring('package:apple_liquid_glass/'.length);
  final folder = Directory('lib/src/${path.replaceFirst('.dart', '')}');
  if (!folder.existsSync()) return const {};
  return {
    for (final file in folder.listSync(recursive: true).whereType<File>())
      for (final match in _reexport.allMatches(file.readAsStringSync()))
        for (final name in match.group(1)!.split(',')) name.trim(),
  };
}

final _implements = RegExp(r'\bimplements ([^{]+)');

final _reexport = RegExp(
  r"^export 'package:(?!apple_liquid_glass/src/)[^']+'\s+show\s+([^;]+);",
  multiLine: true,
);
