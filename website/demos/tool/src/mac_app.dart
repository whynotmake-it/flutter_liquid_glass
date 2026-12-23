import 'dart:io';

import 'package:path/path.dart' as p;

import 'demos.dart';

/// The demos in an app of this Mac, which draws them on its GPU some twenty
/// times faster than the tester on the processor, to the same clock. The app
/// is never seen: tool/mac/MainFlutterWindow.swift.
abstract final class MacApp {
  static final _folder = p.join(root, 'build', 'mac');
  static final _products = p.join(_folder, 'build', 'macos', 'Build');
  static final _bundle = p.join(_products, 'Products', 'Debug', '$package.app');
  static final _content = p.join(_bundle, 'Contents', 'Frameworks');

  static final String program = p.join(_bundle, 'Contents', 'MacOS', package);

  /// What makes the app do the [job] as a tester does: the platform it draws
  /// for, no menus, haptics or settings of this Mac, and assets read without
  /// waiting.
  static Map<String, String> environment(String job) => {
    'RECORD_JOB': job,
    'FLUTTER_TEST': 'true',
    'APP_NAME': package,
    'UNIT_TEST_ASSETS': p.join(
      _content,
      'App.framework',
      'Resources',
      'flutter_assets',
    ),
  };

  /// Builds the app with the demos [ids]; gives what went wrong, or null.
  static Future<String?> build(List<String> ids) async {
    await _create();
    _edit(p.join(_folder, 'pubspec.yaml'), (_) => _pubspec());
    writeWhole(
      p.join(_folder, 'main.dart'),
      entryOf(
        ids,
        records: 'record',
        takes: 'test/src/takes.dart',
        before: '''
  AutomatedTestWidgetsFlutterBinding.ensureInitialized();
  tearDownAll(() => exit(0));''',
        job: "Platform.environment['RECORD_JOB']!",
      ),
    );
    final run = await Process.run('flutter', [
      ...['build', 'macos', '--debug', '-t', 'main.dart'],
    ], workingDirectory: _folder);
    return run.exitCode == 0 ? null : '${run.stdout}${run.stderr}';
  }

  static Future<void> _create() async {
    final window = p.join(root, 'tool', 'mac', 'MainFlutterWindow.swift');
    final runner = p.join(_folder, 'macos', 'Runner');
    if (!Directory(runner).existsSync()) {
      Directory(_folder).createSync(recursive: true);
      final run = await Process.run('flutter', [
        ...['create', '--platforms', 'macos', '--empty'],
        ...['--project-name', package, '.'],
      ], workingDirectory: _folder);
      if (run.exitCode != 0) throw StateError('${run.stdout}${run.stderr}');
      Directory(p.join(_folder, 'lib')).deleteSync(recursive: true);
      File(p.join(_folder, 'analysis_options.yaml')).deleteSync();
      for (final entitlements in ['DebugProfile', 'Release']) {
        _edit(p.join(runner, '$entitlements.entitlements'), (text) {
          return text.replaceFirstMapped(
            RegExp(r'(app-sandbox</key>\s*)<true/>'),
            (match) => '${match[1]}<false/>',
          );
        });
      }
      _edit(p.join(runner, 'Info.plist'), (text) {
        final keys = [
          for (final key in [
            'LSBackgroundOnly',
            'FLTEnableImpeller',
            'FLTEnableFlutterGPU',
          ])
            '\t<key>$key</key>\n\t<true/>\n',
        ];
        return text.replaceFirst(
          '</dict>\n</plist>',
          '${keys.join()}</dict>\n</plist>',
        );
      });
    }
    for (final folder in ['lib', 'record', 'assets', 'test']) {
      final link = Link(p.join(_folder, folder));
      if (!link.existsSync()) link.createSync(p.join(root, folder));
    }
    _edit(
      p.join(runner, 'MainFlutterWindow.swift'),
      (_) => File(window).readAsStringSync(),
    );
  }

  static void _edit(String path, String Function(String text) change) {
    final before = File(path).readAsStringSync();
    final after = change(before);
    if (after != before) writeWhole(path, after);
  }

  static String _pubspec() =>
      File(p.join(root, 'pubspec.yaml')).readAsStringSync().replaceAllMapped(
        RegExp(r'path: (\.\./\S+)'),
        (match) => 'path: ${p.normalize(p.join(root, match[1]))}',
      );
}

/// A program that records what [job] asks for of the demos [ids], whose
/// scripts and [takes] are reached over the paths given.
String entryOf(
  List<String> ids, {
  required String records,
  required String takes,
  required String before,
  required String job,
}) {
  final imports = StringBuffer();
  final demos = StringBuffer();
  for (final (i, id) in ids.indexed) {
    final hasScript = File(scriptFile(id)).existsSync();
    imports.writeln("import 'package:$package/demos/$id.dart' as d$i;");
    if (hasScript) imports.writeln("import '$records/$id.dart' as s$i;");
    demos.writeln("    '$id': (d$i.demo, ${hasScript ? 's$i.script' : null}),");
  }
  return '''
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
${imports}import '$takes';

void main() {
$before
  recordTakes($job, {
$demos  });
}
''';
}
