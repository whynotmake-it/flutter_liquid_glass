import 'dart:convert';
import 'dart:io';

/// A copy of `test/fixtures/api` in a new temporary directory, with the
/// package `high` resolved, as `pub get` would leave it.
Directory copyFixtures() {
  final temp = Directory(
    Directory.systemTemp.createTempSync('docs_api_').resolveSymbolicLinksSync(),
  );
  final fixtures = Directory('test/fixtures/api');
  for (final entity in fixtures.listSync(recursive: true)) {
    if (entity is! File) continue;
    final relative = entity.path.substring(fixtures.path.length + 1);
    final copy = File('${temp.path}/$relative');
    copy.parent.createSync(recursive: true);
    entity.copySync(copy.path);
  }
  final config = File('${temp.path}/high/.dart_tool/package_config.json');
  config.parent.createSync(recursive: true);
  config.writeAsStringSync(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final (name, root) in [('high', '../'), ('low', '../../low/')])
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

/// Plain text of the `Inline[]` [code].
String textOf(Object? code) => [
  for (final part in code! as List<Object?>)
    if (part case {'text': final String text}) text else part! as String,
].join();
