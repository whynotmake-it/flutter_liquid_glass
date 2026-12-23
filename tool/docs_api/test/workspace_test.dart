@Timeout(Duration(minutes: 5))
library;

import 'dart:convert';
import 'dart:io';

import 'package:docs_api/src/api.dart';
import 'package:docs_api/src/ids.dart';
import 'package:test/test.dart';

/// Holds what the site documents to the reviewed API of the packages.
void main() {
  late Map<String, Object?> api;
  late Map<String, Object?> symbols;

  setUpAll(() async {
    final docs = await readApi(Directory('../..'));
    api = jsonDecode(jsonEncode(docs.json)) as Map<String, Object?>;
    symbols = api['symbols']! as Map<String, Object?>;
  });

  for (final package in documentedPackages) {
    test('documents every public name of $package', () {
      final names = <String>{};
      for (final entry in api['packages']! as List<Object?>) {
        if (entry
            case {
              'name': final String name,
              'libraries': final List<Object?> libraries,
            }
            when name == package) {
          for (final library in libraries.cast<Map<String, Object?>>()) {
            for (final id in library['exports']! as List<Object?>) {
              expect(symbols, contains(id));
              names.add('$id'.split('/').last);
            }
            if (library['reexports'] case final List<Object?> others) {
              for (final other in others.cast<Map<String, Object?>>()) {
                names.add('${other['name']}');
              }
            }
          }
        }
      }
      final reviewed = File(
        '../../packages/$package/test/api/public_names.txt',
      ).readAsLinesSync();
      expect(names, reviewed.toSet());
    });
  }

  test('every id a doc or a signature links to exists, once', () {
    final ids = symbols.keys.toList();
    for (final symbol in symbols.values.cast<Map<String, Object?>>()) {
      for (final key in ['constructors', 'values', 'members']) {
        if (symbol[key] case final List<Object?> entries) {
          for (final entry in entries.cast<Map<String, Object?>>()) {
            ids.add('${entry['id']}');
          }
        }
      }
    }
    final known = ids.toSet();
    expect(ids, hasLength(known.length));
    final missing = <String>{};
    void check(String id) {
      if (!known.contains(id)) missing.add(id);
    }

    void walk(Object? value) {
      switch (value) {
        case Map<String, Object?>():
          for (final MapEntry(:key, :value) in value.entries) {
            if (value is String) {
              if (key == 'ref') check(value);
              if ((key == 'from' || key == 'overrides') &&
                  value.contains('/') &&
                  !value.startsWith('https:')) {
                check(value);
              }
              for (final match in RegExp(
                r'\]\(api:([^)]+)\)',
              ).allMatches(value)) {
                check(Uri.decodeComponent(match[1]!));
              }
            } else {
              walk(value);
            }
          }
        case List<Object?>():
          value.forEach(walk);
      }
    }

    walk(api);
    expect(missing, isEmpty);
  });
}
