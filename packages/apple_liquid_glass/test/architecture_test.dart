import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('public libraries', () {
    final export = RegExp(
      r'''export\s+'([^']+)'\s*(show\s+([^;]*))?;''',
      multiLine: true,
    );
    final libraries = [
      for (final folder in ['lib', 'lib/motion'])
        ...Directory(folder).listSync().whereType<File>().where(
          (file) => file.path.endsWith('.dart'),
        ),
    ];

    test('export their own files by show lists only', () {
      final offenders = <String>[];
      for (final library in libraries) {
        for (final match in export.allMatches(library.readAsStringSync())) {
          final uri = match.group(1)!;
          final source = uri.startsWith('src/') || uri.startsWith('../src/');
          final whole = !source && !uri.startsWith('package:');
          if (whole) continue;
          // The controls take the renderer's shapes and fields.
          final foreign =
              uri.startsWith('package:') &&
              uri != 'package:liquid_glass_renderer/painting.dart';
          if (foreign || match.group(2) == null) {
            offenders.add('${library.path}: $uri');
          }
        }
      }
      expect(offenders, isEmpty);
    });

    test('show no internal name', () {
      final offenders = <String>[];
      for (final library in libraries) {
        for (final match in export.allMatches(library.readAsStringSync())) {
          final names = match.group(3);
          if (names == null || match.group(1)!.startsWith('package:')) continue;
          final source = File(
            '${library.parent.path}/${match.group(1)}',
          ).readAsStringSync();
          for (final name in names.split(',').map((name) => name.trim())) {
            final declared = RegExp(
              r'((?:^@\w+(?:\([^)]*\))?\n)*)^[^\n/]*?'
              r'(?:class|enum|typedef|mixin|extension)\s+(?:const\s+)?'
              '$name\\b',
              multiLine: true,
            ).firstMatch(source);
            if (declared?.group(1)?.contains('@internal') ?? false) {
              offenders.add('${library.path}: $name');
            }
          }
        }
      }
      expect(offenders, isEmpty);
    });
  });
}
