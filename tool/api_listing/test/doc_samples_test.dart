import 'dart:convert';
import 'dart:io';

import 'package:api_listing/api_listing.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late Directory docs;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('doc_samples_');
    final fixtures = Directory('test/fixtures');
    for (final entity in fixtures.listSync(recursive: true)) {
      if (entity is! File) continue;
      final relative = entity.path.substring(fixtures.path.length + 1);
      if (!relative.startsWith('docs/') && !relative.startsWith('flutter/')) {
        continue;
      }
      final copy = File('${temp.path}/$relative');
      copy.parent.createSync(recursive: true);
      entity.copySync(copy.path);
    }
    docs = Directory('${temp.path}/docs');
    final config = File('${docs.path}/.dart_tool/package_config.json');
    config.parent.createSync(recursive: true);
    config.writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final (name, root) in [
            ('docs', '../'),
            ('flutter', '../../flutter/'),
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
  });

  tearDown(() => temp.deleteSync(recursive: true));

  void write(String path, String text) {
    final file = File('${docs.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  String doc(List<String> samples) => [
    for (final sample in samples) ...[
      '/// ```dart',
      for (final line in sample.split('\n')) '/// $line'.trimRight(),
      '/// ```',
    ],
    'void documented() {}',
    '',
  ].join('\n');

  test('a sample compiles as members, declarations, statements or an '
      'expression', () async {
    write(
      'lib/src/shapes.dart',
      doc([
        'class Full extends Gauge {\n  const Full() : super(value: 1);\n}',
        'static const full = Gauge(value: 1);\n\nvoid tap() => show(full);',
        'show(const Gauge(value: 2));\nsetState(() {});',
        'gauge: Gauge(value: mounted ? 1 : 0),',
        'void later() {\n  ...\n}',
        'const level = 0.5;\nfinal gauge = Gauge(value: level);',
      ]),
    );
    final report = await analyzeDocSamples(docs);
    expect(report.failures, isEmpty);
    expect(report.samples, 6);
  });

  test('a call is resolved, not read as a method without a body', () async {
    write('lib/src/call.dart', doc(['gone(gauge);']));
    final report = await analyzeDocSamples(docs);
    expect(
      report.failures.join('\n'),
      "lib/src/call.dart:2: Undefined name 'gone'. "
      '(undefined_unqualified_name_read)\n'
      "lib/src/call.dart:2: Undefined name 'gauge'. "
      '(undefined_unqualified_name_read)',
    );
  });

  test('a stale name fails at its line in the dartdoc', () async {
    write('lib/src/stale.dart', doc(['show(\n  Gauge(reading: 1),\n);']));
    final report = await analyzeDocSamples(docs);
    expect(
      report.failures.join('\n'),
      "lib/src/stale.dart:3: The named parameter 'reading' isn't defined. "
      '(undefined_named_parameter)\n'
      "lib/src/stale.dart:3: The named parameter 'value' is required, but "
      "there's no corresponding argument. (missing_required_argument)",
    );
  });

  test('an assumed name is declared for its file only', () async {
    write('lib/src/a.dart', doc(['show(Gauge(value: level));']));
    write('lib/src/b.dart', doc(['show(Gauge(value: level));']));
    write(
      docSampleAssumptions,
      '# every sample\n\n# lib/src/a.dart\nconst level = 0.5;\n'
      '# lib/src/gone.dart\nconst level = 1.0;\n',
    );
    final report = await analyzeDocSamples(docs);
    expect(
      report.failures.join('\n'),
      '$docSampleAssumptions: the section "# lib/src/gone.dart" names a file '
      'with no dart sample.\n'
      "lib/src/b.dart:2: Undefined name 'level'. "
      '(undefined_unqualified_name_read)',
    );
  });

  test('a sample declares an assumed name itself', () async {
    write(
      'lib/src/own.dart',
      doc([
        'const level = 1.0;\n\nclass Full {}',
        'show(Gauge(value: level));',
      ]),
    );
    write(docSampleAssumptions, 'const level = 0.5;\n');
    final report = await analyzeDocSamples(docs);
    expect(report.failures, isEmpty);
  });

  test('main is a program, not a member', () async {
    write('lib/src/main.dart', doc(['void main() {\n  setState(() {});\n}']));
    final report = await analyzeDocSamples(docs);
    expect(
      report.failures.join('\n'),
      "lib/src/main.dart:3: Undefined name 'setState'. "
      '(undefined_unqualified_name_read)',
    );
  });

  test('a sample of the README or of a skill compiles, indented or not, '
      'with imports of its own', () async {
    write(
      'README.md',
      '# docs\n\n- A gauge:\n\n  ```dart\n'
          "  import 'package:flutter/widgets.dart';\n\n"
          '  final gauge = Gauge(value: 1);\n'
          '  ```\n\n```yaml\nnot: dart\n```\n',
    );
    write(
      'skills/docs-gauges/SKILL.md',
      '---\nname: docs-gauges\n---\n\n```dart\nshow(const Gauge(value: 2));\n'
          '```\n',
    );
    final report = await analyzeDocSamples(docs);
    expect(report.failures, isEmpty);
    expect(report.samples, 2);
  });

  test('a stale name in a skill fails at its line in the skill', () async {
    write(
      'skills/docs-gauges/references/more.md',
      '# More\n\n```dart\nshow(\n  Gauge(reading: 1),\n);\n```\n',
    );
    write(
      docSampleAssumptions,
      '# skills/docs-gauges/references/more.md\nconst level = 0.5;\n',
    );
    final report = await analyzeDocSamples(docs);
    expect(
      report.failures.join('\n'),
      "skills/docs-gauges/references/more.md:5: The named parameter 'reading' "
      "isn't defined. (undefined_named_parameter)\n"
      "skills/docs-gauges/references/more.md:5: The named parameter 'value' is "
      "required, but there's no corresponding argument. "
      '(missing_required_argument)',
    );
  });

  test('a sample that parses as no shape fails', () async {
    write('lib/src/broken.dart', doc(['Gauge(value: 1) Gauge(value: 2)']));
    final report = await analyzeDocSamples(docs);
    expect(
      report.failures.join('\n'),
      'lib/src/broken.dart:2: the sample parses neither as members, '
      'declarations, statements nor an expression.',
    );
  });
}
