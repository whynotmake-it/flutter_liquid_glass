import 'dart:convert';
import 'dart:io';

/// A copy of `test/fixtures` in a new temporary directory, with `sample`
/// resolved: its package config points at the copies of `sample`, `dep` and
/// `meta`, as `pub get` would write it.
Directory copyFixtures() {
  final temp = Directory.systemTemp.createTempSync('api_listing_');
  final fixtures = Directory('test/fixtures');
  for (final entity in fixtures.listSync(recursive: true)) {
    if (entity is! File) continue;
    final relative = entity.path.substring(fixtures.path.length + 1);
    final copy = File('${temp.path}/$relative');
    copy.parent.createSync(recursive: true);
    entity.copySync(copy.path);
  }
  final config = File('${temp.path}/sample/.dart_tool/package_config.json');
  config.parent.createSync(recursive: true);
  config.writeAsStringSync(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final (name, root) in [
          ('sample', '../'),
          ('dep', '../../dep/'),
          ('meta', '../../meta/'),
        ])
          {
            'name': name,
            'rootUri': root,
            'packageUri': 'lib/',
            'languageVersion': '3.13',
          },
      ],
    }),
  );
  return temp;
}
