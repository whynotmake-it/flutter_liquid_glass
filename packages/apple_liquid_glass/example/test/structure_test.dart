import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

const _self = 'package:apple_liquid_glass_example/';

Iterable<File> _dartFiles(String folder) =>
    Directory(folder)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

/// The files [file] names in its directives, as paths under the example's
/// root (`lib/...`), and the package URIs it names elsewhere.
Iterable<String> _targets(File file) sync* {
  for (final match in _directive.allMatches(file.readAsStringSync())) {
    final uri = match.group(1)!;
    if (uri.startsWith(_self)) {
      yield 'lib/${uri.substring(_self.length)}';
    } else if (uri.contains(':')) {
      yield uri;
    } else {
      final base = Uri.file('${Directory.current.path}/${file.path}');
      final path = base.resolve(uri).toFilePath();
      yield path.substring(Directory.current.path.length + 1);
    }
  }
}

void main() {
  test('the gallery and the short program import nothing of lib/bench: '
      'the benches stand on the gallery, never the other way', () {
    final crossings = [
      for (final file in _dartFiles('lib'))
        if (!file.path.startsWith('lib/bench/'))
          for (final target in _targets(file))
            if (target.startsWith('lib/bench/')) '${file.path} -> $target',
    ];
    expect(crossings, isEmpty);
  });

  test('the short program is one file under 120 lines on the public '
      'libraries of its packages', () {
    final main = File('lib/main.dart');
    final targets = _targets(main).toList();
    expect(
      targets.where((t) => t.startsWith('lib/') || t.contains('/src/')),
      isEmpty,
    );
    expect(
      targets,
      contains('package:apple_liquid_glass/apple_liquid_glass.dart'),
    );
    expect(main.readAsLinesSync().length, lessThan(120));
  });
}
