@Timeout(Duration(minutes: 5))
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:docs_api/src/samples.dart';
import 'package:docs_api/src/samples_site.dart';
import 'package:glob/glob.dart';
import 'package:test/test.dart';

const _flutter = '''
abstract class BuildContext {}
abstract class Widget {
  const Widget({this.key});
  final Object? key;
}
abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
  Widget build(BuildContext context);
}
abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
}
abstract class State<T extends StatefulWidget> {
  BuildContext get context => throw UnimplementedError();
  T get widget => throw UnimplementedError();
  bool get mounted => true;
  void setState(void Function() fn) {}
}
class Text extends StatelessWidget {
  const Text(this.data, {super.key});
  final String data;
  @override
  Widget build(BuildContext context) => this;
}
void runApp(Widget app) {}
''';

const _glass = '''
import 'package:flutter/widgets.dart';

enum GlassButtonSize { small, large }

class GlassButtonStyle {
  const GlassButtonStyle({this.radius = 0});
  final double radius;
  GlassButtonStyle copyWith({double? radius}) => this;
}

class GlassButton extends StatelessWidget {
  const GlassButton({
    required this.child,
    this.onPressed,
    this.size = GlassButtonSize.small,
    this.style,
    super.key,
  });
  const GlassButton.icon({required this.child, super.key})
    : onPressed = null,
      size = GlassButtonSize.small,
      style = null;
  final Widget child;
  final void Function()? onPressed;
  final GlassButtonSize size;
  final GlassButtonStyle? style;
  @override
  Widget build(BuildContext context) => child;
}

Future<void> showGlassSheet(BuildContext context, {bool full = false}) async {}

@Deprecated('Use GlassButton')
class OldButton {
  const OldButton();
}
''';

const _button = '''
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

class Basic extends StatelessWidget {
  const Basic({super.key});

  @override
  Widget build(BuildContext context) {
    // #docregion style
    const style = GlassButtonStyle(radius: 4);
    // #enddocregion style
    return const GlassButton(
      style: style,
      size: GlassButtonSize.large,
      child: Text('Tap'),
    );
  }
}

const demo = Demo(child: Basic());
''';

void main() {
  late Directory temp;
  late SampleSite site;

  void write(String path, String text) {
    final file = File('${temp.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  void config(String root, Map<String, String> packages) => write(
    '$root/.dart_tool/package_config.json',
    jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final MapEntry(key: name, value: folder) in packages.entries)
          {
            'name': name,
            'rootUri': Uri.directory('${temp.path}/$folder').toString(),
            'packageUri': 'lib/',
            'languageVersion': '3.13',
          },
      ],
    }),
  );

  void page(String name, String text) =>
      write('website/src/content/docs/$name', text);

  String fence(String code, {String meta = ''}) =>
      '```dart${meta.isEmpty ? '' : ' $meta'}\n$code\n```\n';

  setUp(() {
    temp = Directory(
      Directory.systemTemp
          .createTempSync('docs_samples_')
          .resolveSymbolicLinksSync(),
    );
    site = SampleSite(Directory('${temp.path}/website'));
    for (final library in const [
      'foundation',
      'gestures',
      'physics',
      'rendering',
      'scheduler',
      'services',
    ]) {
      write('packages/flutter/lib/$library.dart', '');
    }
    write('packages/flutter/lib/widgets.dart', _flutter);
    write('packages/apple_liquid_glass/lib/apple_liquid_glass.dart', _glass);
    write('website/demos/lib/stage.dart', '''
import 'package:flutter/widgets.dart';

class Demo {
  const Demo({required this.child});
  final Widget child;
}
''');
    write('website/demos/lib/demos/button/basic.dart', _button);
    const packages = {
      'flutter': 'packages/flutter',
      'apple_liquid_glass': 'packages/apple_liquid_glass',
      'glass_docs_demos': 'website/demos',
    };
    config('website/demos', packages);
    config('packages/app', {
      ...packages,
      'app': 'packages/app',
      'extra': 'packages/extra',
    });
  });

  tearDown(() => temp.deleteSync(recursive: true));

  Map<String, Object?> sampleOf(SamplesReport report, String code) =>
      report.fences[sha1.convert(utf8.encode(code)).toString()]!
          as Map<String, Object?>;

  List<String> links(Object? sample) {
    final view = sample! as Map<String, Object?>;
    final text = view['text']! as String;
    return [
      for (final link in view['links']! as List<Object?>)
        if (link case [
          final int start,
          final int end,
          final String target,
          ...final hover,
        ])
          [
            text.substring(start, end),
            if (target.isNotEmpty) target,
            for (final type in hover) '($type)',
          ].join(' '),
    ];
  }

  const docs = 'https://api.flutter.dev/flutter';

  test('a fence of each shape links what it names', () async {
    const statements =
        'const style = GlassButtonStyle(radius: 2);\n'
        'await showGlassSheet(context, full: true);\n'
        'const GlassButton.icon(child: Text("a"));\n'
        'style.copyWith(radius: 3);';
    const argument = 'size: GlassButtonSize.large,';
    const members =
        'var _on = false;\n\nvoid toggle() => setState(() => _on = !_on);';
    final indented = fence(argument, meta: 'title="a" {1}').trim();
    final quoted = fence(members).trim();
    page(
      'button.mdx',
      '${fence(statements)}\n<Tabs>\n  <Tab>\n'
          '    ${indented.replaceAll('\n', '\n    ')}\n  </Tab>\n</Tabs>\n\n'
          '> ${quoted.replaceAll('\n', '\n> ')}\n',
    );
    final report = await checkSamples(site);
    expect(report.failures, isEmpty);
    expect(report.fences, hasLength(3));
    expect(links(sampleOf(report, statements)), [
      'style (GlassButtonStyle style)',
      'GlassButtonStyle apple_liquid_glass/GlassButtonStyle',
      'radius apple_liquid_glass/GlassButtonStyle#radius',
      'showGlassSheet apple_liquid_glass/showGlassSheet',
      'context $docs/widgets/State/context.html',
      'full apple_liquid_glass/showGlassSheet',
      'GlassButton apple_liquid_glass/GlassButton#icon',
      'icon apple_liquid_glass/GlassButton#icon',
      'child apple_liquid_glass/GlassButton#child',
      'Text $docs/widgets/Text-class.html',
      'style (GlassButtonStyle style)',
      'copyWith apple_liquid_glass/GlassButtonStyle#copyWith',
      'radius apple_liquid_glass/GlassButtonStyle#copyWith',
    ]);
    expect(links(sampleOf(report, argument)), [
      'GlassButtonSize apple_liquid_glass/GlassButtonSize',
      'large apple_liquid_glass/GlassButtonSize#large',
    ]);
    expect(links(sampleOf(report, members)), [
      '_on (bool _on)',
      'setState $docs/widgets/State/setState.html',
      '_on (bool _on)',
      '_on (bool _on)',
    ]);
  });

  test('an error stands at its line of the page', () async {
    page(
      'broken.mdx',
      '---\ntitle: Broken\n---\n\n'
          '${fence('showGlassSheet(\n  context,\n  half: true,\n);')}\n'
          '${fence('GlassButton( GlassButton(')}\n'
          '${fence('const OldButton();')}',
    );
    final report = await checkSamples(site);
    const file = 'website/src/content/docs/broken.mdx';
    expect(report.failures, [
      startsWith("$file:8: The named parameter 'half' isn't defined."),
      startsWith('$file:13: the sample parses neither as'),
      startsWith("$file:17: 'OldButton' is deprecated"),
    ]);
  });

  test('nocheck compiles nothing, needs a reason and still parses', () async {
    page(
      'later.md',
      '${fence('gone();', meta: 'nocheck="until 2.0"')}\n'
          '${fence('gone();', meta: 'nocheck')}\n'
          '${fence('gone( gone(', meta: 'nocheck="until 2.0"')}',
    );
    final report = await checkSamples(site);
    const file = 'website/src/content/docs/later.md';
    expect(report.unchecked, [
      '$file:1: until 2.0',
      '$file:5: ',
      '$file:9: until 2.0',
    ]);
    expect(report.failures, [
      startsWith('$file:5: nocheck needs a reason.'),
      startsWith('$file:10: the sample parses neither as'),
    ]);
  });

  test(
    'names come from the assumptions, unless a fence declares them',
    () async {
      write(
        'website/src/content/assume.dart.txt',
        'class Home extends StatelessWidget {\n  const Home();\n\n'
            '  @override\n  Widget build(BuildContext context) => this;\n}\n\n'
            '# a.mdx\nconst level = 0.5;\n\n# gone.mdx\nconst level = 1.0;\n',
      );
      page('a.mdx', fence('runApp(const Home());\nprint(level);'));
      page('b.mdx', '${fence('class Home {}')}\n${fence('print(level);')}');
      final report = await checkSamples(site);
      expect(report.failures, [
        startsWith('website/src/content/assume.dart.txt: The section "# gone'),
        startsWith(
          "website/src/content/docs/b.mdx:6: Undefined name 'level'.",
        ),
      ]);
    },
  );

  test('a page has assumptions of its own above the shared ones', () async {
    write(
      'website/src/content/assume.dart.txt',
      'const level = 0.5;\nconst size = 1;\n',
    );
    write('packages/apple_liquid_glass/lib/own.dart', 'class Text {}\n');
    write(
      'website/src/content/assume/guides/a.dart.txt',
      "# the page's own\nimport 'package:apple_liquid_glass/own.dart';\n"
          "const level = 'high';\nfinal Gone gone = level;\n",
    );
    write('website/src/content/assume/gone.dart.txt', 'const level = 1;\n');
    page(
      'guides/a.mdx',
      fence('final String text = level;\nfinal int width = size;\nText();'),
    );
    page('b.mdx', fence('final double width = level;'));
    final report = await checkSamples(site);
    expect(report.failures, [
      startsWith(
        'website/src/content/assume/gone.dart.txt:1: No page "gone"',
      ),
      startsWith(
        "website/src/content/assume/guides/a.dart.txt:4: Undefined class 'Gone",
      ),
    ]);
  });

  test("a program's imports win and must be complete", () async {
    write('packages/apple_liquid_glass/lib/own.dart', 'class Text {}\n');
    const program =
        "import 'package:apple_liquid_glass/own.dart';\n\n"
        'void main() {\n  print(Text());\n  runApp(null);\n}';
    page(
      'start.mdx',
      '${fence(program)}\n'
          "${fence("import 'package:apple_liquid_glass/own.dart';\n\n"
          'final Text text = Text();')}",
    );
    final report = await checkSamples(site);
    const file = 'website/src/content/docs/start.mdx';
    expect(report.failures, [
      startsWith("$file:6: The argument type 'Null'"),
      startsWith('$file:6: No import brings "runApp".'),
    ]);
  });

  test('a demo shows its widget, its regions and what it uses', () async {
    page('button.mdx', '<Demo id="button/basic" region="style" />');
    final report = await checkSamples(site);
    expect(report.failures, isEmpty);
    final demo = report.demos['button/basic']! as Map<String, Object?>;
    expect(demo['file'], 'website/demos/lib/demos/button/basic.dart');
    expect(demo['uses'], [
      'apple_liquid_glass/GlassButton',
      'apple_liquid_glass/GlassButtonStyle',
      'apple_liquid_glass/GlassButtonSize',
    ]);
    final code = demo['code']! as Map<String, Object?>;
    expect(code, demo['full']);
    expect(
      code['text'],
      allOf(
        startsWith("import 'package:apple_liquid_glass"),
        isNot(contains('stage.dart')),
        isNot(contains('docregion')),
        endsWith('    );\n  }\n}'),
      ),
    );
    final style = (demo['regions']! as Map<String, Object?>)['style'];
    expect((style! as Map<String, Object?>)['text'], startsWith('const style'));
    expect(links(style), [
      'style (GlassButtonStyle style)',
      'GlassButtonStyle apple_liquid_glass/GlassButtonStyle',
      'radius apple_liquid_glass/GlassButtonStyle#radius',
    ]);
  });

  test('a name of a neighboring file leads to that file', () async {
    write('website/demos/lib/src/paper.dart', """
class Paper {
  const Paper();

  static const Object ruled = 1;
}
""");
    write('website/demos/lib/demos/button/paper.dart', """
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/src/paper.dart';
import 'package:glass_docs_demos/stage.dart';

const Object sheet = Paper();
const Object ruled = Paper.ruled;

const demo = Demo(child: Text('a'));
""");
    page('button.mdx', '<Demo id="button/paper" />');
    final report = await checkSamples(site);
    expect(report.failures, isEmpty);
    final demo = report.demos['button/paper']! as Map<String, Object?>;
    const paper = 'repo:website/demos/lib/src/paper.dart';
    expect(links(demo['code']), [
      'Object https://api.flutter.dev/flutter/dart-core/Object-class.html',
      'Paper $paper#L1',
      'Object https://api.flutter.dev/flutter/dart-core/Object-class.html',
      'Paper $paper#L1',
      'ruled $paper#L4',
    ]);
  });

  test('a source is resolved in its own package', () async {
    write('packages/extra/lib/extra.dart', 'const extra = 1;\n');
    write(
      'packages/app/lib/lamp.dart',
      "import 'package:apple_liquid_glass/apple_liquid_glass.dart';\n"
          "import 'package:extra/extra.dart';\n\n"
          '// #docregion lamp\n'
          'final lamp = GlassButtonStyle(radius: extra.toDouble());\n'
          '// #enddocregion lamp\n',
    );
    page(
      'lamp.mdx',
      '<Source path="packages/app/lib/lamp.dart" region="lamp" />\n'
          '<Source path="packages/app/lib/lamp.dart" region="gone" />\n'
          '<Source\n  path="packages/app/lib/gone.dart" />\n'
          '<Demo id="button/gone" />\n',
    );
    final report = await checkSamples(site);
    const file = 'website/src/content/docs/lamp.mdx';
    expect(report.failures, [
      '$file:3: No file packages/app/lib/gone.dart. (source)',
      '$file:2: packages/app/lib/lamp.dart has no region "gone". (source)',
      '$file:5: No demo "button/gone". (demo)',
    ]);
    final source =
        report.sources['packages/app/lib/lamp.dart#lamp']!
            as Map<String, Object?>;
    expect(source['startLine'], 5);
    expect(
      source['text'],
      'final lamp = GlassButtonStyle(radius: extra.toDouble());',
    );
    expect(jsonEncode(report.sources), isNot(contains('pub.dev')));
  });

  test('a second run resolves only what changed', () async {
    page('a.mdx', fence('const GlassButtonStyle();'));
    page('b.mdx', fence('const GlassButtonStyle(radius: 1);'));
    expect((await checkSamples(site)).analyzed, 3);
    final again = await checkSamples(site);
    expect(again.analyzed, 0);
    expect(again.toJson(), (await checkSamples(site)).toJson());
    page('b.mdx', fence('const GlassButtonStyle(radius: 2);'));
    expect((await checkSamples(site)).analyzed, 1);
    write('website/demos/lib/stage.dart', '''
import 'package:flutter/widgets.dart';

class Demo {
  const Demo({required this.child, this.zoom = 1});
  final Widget child;
  final double zoom;
}
''');
    expect((await checkSamples(site)).analyzed, 1);
    write(
      'packages/apple_liquid_glass/lib/apple_liquid_glass.dart',
      _glass
          .replaceAll('this.radius', 'this.corner')
          .replaceAll(
            'final double radius',
            'final double corner',
          ),
    );
    final broken = await checkSamples(site);
    expect(broken.analyzed, 3);
    expect(broken.failures, [
      startsWith('website/src/content/docs/b.mdx:2: '),
      startsWith('website/demos/lib/demos/button/basic.dart:11: '),
    ]);
  });

  test('a file of another package leaves the other results in use', () async {
    page('guides/a.mdx', fence('const GlassButtonStyle();'));
    write('packages/extra/lib/extra.dart', 'const extra = 1;\n');
    write(
      'packages/app/lib/lamp.dart',
      "import 'package:extra/extra.dart';\n\nfinal lamp = extra;\n",
    );
    page('lamp.mdx', '<Source path="packages/app/lib/lamp.dart" />');
    expect((await checkSamples(site, only: [Glob('guides/a')])).analyzed, 1);
    expect((await checkSamples(site)).analyzed, 2);
    expect((await checkSamples(site)).analyzed, 0);
    expect((await checkSamples(site, only: [Glob('*/*')])).analyzed, 0);
    config('packages/app', {
      'flutter': 'packages/flutter',
      'apple_liquid_glass': 'packages/apple_liquid_glass',
      'app': 'packages/app',
      'extra': 'packages/other',
    });
    write('packages/other/lib/extra.dart', 'const extra = 1.5;\n');
    expect((await checkSamples(site)).analyzed, 1);
  });

  test('only limits the pages, and adds to what the site has', () async {
    page('guides/a.mdx', fence('gone();'));
    page(
      'guides/b.mdx',
      '${fence('const GlassButtonStyle();')}\n<Demo id="button/basic" />',
    );
    write('website/demos/lib/demos/other/basic.dart', _button);
    final out = '${temp.path}/samples.json';
    File(out).writeAsStringSync(
      jsonEncode({
        'fences': {'kept': 1},
        'demos': <String, Object?>{},
        'sources': <String, Object?>{},
      }),
    );
    final report = await checkSamples(site, only: [Glob('guides/b')]);
    expect(report.failures, isEmpty);
    expect(report.demos.keys, ['button/basic']);
    writeSamples(report, site, out, merge: true);
    final written =
        jsonDecode(File(out).readAsStringSync()) as Map<String, Object?>;
    expect(written['fences'], hasLength(2));
    expect(
      (await checkSamples(site, only: [Glob('demos/other/*')])).demos.keys,
      ['other/basic'],
    );
  });

  test('a full run keeps what others wrote while it resolved', () async {
    final read = fence('const GlassButtonStyle();');
    page('guides/a.mdx', read);
    final out = '${temp.path}/samples.json';
    final report = await checkSamples(site);

    page('guides/b.mdx', fence('const GlassButtonStyle(radius: 2);'));
    write('website/demos/lib/demos/other/basic.dart', _button);
    write(
      'website/demos/lib/demos/button/basic.dart',
      _button.replaceAll("'Tap'", "'Later'"),
    );
    final later = await checkSamples(
      site,
      only: [Glob('guides/b'), Glob('demos/*/*')],
    );
    writeSamples(later, site, out, merge: true);
    writeSamples(report, site, out);

    Map<String, Object?> written(String kind) =>
        (jsonDecode(File(out).readAsStringSync())
                as Map<String, Object?>)[kind]!
            as Map<String, Object?>;
    expect(
      written('fences').keys,
      unorderedEquals([...report.fences.keys, ...later.fences.keys]),
    );
    expect(written('demos').keys, ['button/basic', 'other/basic']);
    expect(jsonEncode(written('demos')['button/basic']), contains('Later'));

    File('${site.pages}/guides/b.mdx').deleteSync();
    File('${site.demos}/other/basic.dart').deleteSync();
    writeSamples(await checkSamples(site), site, out);
    expect(written('fences').keys, report.fences.keys);
    expect(written('demos').keys, ['button/basic']);
  });
}
