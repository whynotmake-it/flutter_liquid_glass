import 'dart:convert';
import 'dart:io';

import 'package:api_listing/api_listing.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

void main() {
  late Directory temp;

  setUpAll(() => temp = copyFixtures());

  tearDownAll(() => temp.deleteSync(recursive: true));

  test('lists the names each library exports, re-exports and shows '
      'included, private and hidden names left out', () async {
    final sections = await exportedNames(Directory('${temp.path}/sample'), [
      'package:sample/sample.dart',
      'package:sample/extra.dart',
      'package:dep/dep.dart',
    ]);
    expect(
      writeNameSections(sections),
      '# package:sample/sample.dart (sample 0.0.0)\n'
      'Callback\nGadget\nMode\nShown\nWidget\ntop\n'
      '\n'
      '# package:sample/extra.dart (sample 0.0.0)\n'
      'Extra\nMode\nPair\nPort\n'
      '\n'
      '# package:dep/dep.dart (dep 0.0.0)\n'
      'Shown\n',
    );
  });

  test('a snapshot reads back as the sections it was written from', () {
    final sections = <NameSection>[
      (library: 'package:a/a.dart', source: 'a 1.0.0', names: ['A', 'b']),
      (library: 'package:c/c.dart', source: 'Flutter 3.50.3', names: ['C']),
    ];
    final text = writeNameSections(sections);
    expect(
      text,
      '# package:a/a.dart (a 1.0.0)\nA\nb\n\n'
      '# package:c/c.dart (Flutter 3.50.3)\nC\n',
    );
    final [a, c] = readNameSections(text);
    expect(a.library, 'package:a/a.dart');
    expect(a.source, 'a 1.0.0');
    expect(a.names, ['A', 'b']);
    expect(writeNameSections([a, c]), text);
  });

  final flutter = flutterRootOf(Directory.current);
  test(
    'resolves a pinned package and the Flutter checkout in a project of '
    'its own',
    () async {
      final text = await listNeighbourNames(
        ['package:dep/dep.dart', 'package:flutter/widgets.dart'],
        packages: {'dep': '{path: ${jsonEncode('${temp.path}/dep')}}'},
        flutterRoot: flutter!,
        offline: true,
      );
      final [dep, widgets] = readNameSections(text);
      expect(
        writeNameSections([dep]),
        '# package:dep/dep.dart (dep 0.0.0)\nShown\n',
      );
      expect(widgets.library, 'package:flutter/widgets.dart');
      expect(widgets.source, startsWith('Flutter '));
      expect(widgets.names, containsAll(['StatelessWidget', 'runApp']));
      expect(widgets.names, isNot(contains('_WidgetsAppState')));
    },
    skip: flutter == null
        ? 'needs a Flutter checkout: run it with flutter test, or set '
              'FLUTTER_ROOT'
        : false,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
