import 'dart:convert';
import 'dart:io';

import 'package:api_listing/src/doc_samples.dart';
import 'package:crypto/crypto.dart';
import 'package:glob/glob.dart';
import 'package:path/path.dart' as p;

/// The site's folders and what its pages ask for.
final class SampleSite {
  /// The site at [directory], in a checkout whose root is the folder above.
  SampleSite(Directory directory)
    : root = p.canonicalize(directory.path),
      repo = p.dirname(p.canonicalize(directory.path));

  /// The folder of the site.
  final String root;

  /// The root of the checkout, which failures and `<Source>` paths start at.
  final String repo;

  /// The folder of the pages.
  String get pages => p.join(root, 'src', 'content', 'docs');

  /// The file that declares the names every page's samples may use.
  String get assumptions => p.join(root, 'src', 'content', 'assume.dart.txt');

  /// The folder of the files that declare the names of one page's samples,
  /// each at the path of its page: `widgets/switch.dart.txt` for
  /// `widgets/switch.mdx`.
  String get pageAssumptions => p.join(root, 'src', 'content', 'assume');

  /// The files of [pageAssumptions] by the page they are for, without its
  /// extension.
  Map<String, String> assumptionFiles() => {
    for (final path in _files(pageAssumptions, const {'.txt'}))
      if (path.endsWith(_assumed))
        p.relative(
          path.substring(0, path.length - _assumed.length),
          from: pageAssumptions,
        ): path,
  };

  static const _assumed = '.dart.txt';

  /// The package that holds the demos and sees every documented package.
  String get demoPackage => p.join(root, 'demos');

  /// The folder runs keep their results in.
  String get cache => p.join(demoPackage, '.dart_tool', 'docs_samples');

  /// The folder of the demos.
  String get demos => p.join(demoPackage, 'lib', 'demos');

  /// [path] from the root of the checkout.
  String shown(String path) => p.relative(path, from: repo);

  /// The pages, or those one of [only] matches: globs over the path of a page
  /// below [pages], with or without its extension.
  List<SitePage> readPages({List<Glob>? only}) => [
    for (final path in _files(pages, const {'.md', '.mdx'}))
      if (only == null ||
          only.any((glob) => _matches(glob, p.relative(path, from: pages))))
        SitePage.read(this, path),
  ];

  /// The files of the demos by id (`<area>/<name>`), as absolute paths. A
  /// file whose name starts with `_` is a part of others, not a demo: see
  /// [isDemo].
  Map<String, String> demoFiles() => {
    for (final path in _files(demos, const {'.dart'}))
      p.withoutExtension(p.relative(path, from: demos)): path,
  };

  /// Whether [id] of [demoFiles] is a demo of its own.
  static bool isDemo(String id) => !p.basename(id).startsWith('_');

  static bool _matches(Glob glob, String page) =>
      glob.matches(page) || glob.matches(p.withoutExtension(page));
}

List<String> _files(String directory, Set<String> extensions) {
  if (!Directory(directory).existsSync()) return const [];
  final paths = [
    for (final entity in Directory(directory).listSync(recursive: true))
      if (entity is File && extensions.contains(p.extension(entity.path)))
        entity.path,
  ];
  paths.sort();
  return paths;
}

/// A page of the site: its Dart fences and the files it shows.
final class SitePage {
  SitePage._(this.text, this.fences, this.sources, this.demos, this.failures);

  /// Reads the page at [path].
  factory SitePage.read(SampleSite site, String path) {
    final text = File(path).readAsStringSync();
    final lines = const LineSplitter().convert(text);
    final prose = [...lines];
    final name = p.relative(path, from: site.pages);
    final shown = site.shown(path);
    final fences = <PageFence>[];
    final failures = <String>[];
    for (var i = 0; i < lines.length; i++) {
      final open = _open.firstMatch(lines[i]);
      if (open == null) continue;
      final mark = open[3]!;
      final close = RegExp(
        '^[\\s>]*${RegExp.escape(mark[0])}{${mark.length},}\\s*\$',
      );
      var end = i + 1;
      while (end < lines.length && !close.hasMatch(lines[end])) {
        end++;
      }
      if (open[4] == 'dart') {
        final nocheck = _nocheck.firstMatch(open[5]!);
        final reason = (nocheck?[1] ?? nocheck?[2])?.trim();
        if (nocheck != null && (reason == null || reason.isEmpty)) {
          failures.add('$shown:${i + 1}: nocheck needs a reason. (nocheck)');
        }
        final quotes = '>'.allMatches(open[1]!).length;
        fences.add(
          PageFence(
            DocSample(name, i + 2, [
              for (final line in lines.sublist(i + 1, end))
                _outdented(line, quotes, open[2]!.length),
            ]),
            shown: shown,
            nocheck: nocheck == null ? null : reason ?? '',
          ),
        );
      }
      prose.fillRange(i, end < lines.length ? end + 1 : end, '');
      i = end;
    }
    final sources = <SiteReference>[];
    final demos = <SiteReference>[];
    final outside = prose.join('\n');
    for (final tag in _tag.allMatches(outside)) {
      final attributes = {
        for (final attribute in _attribute.allMatches(tag[2]!))
          attribute[1]!: attribute[2] ?? attribute[3] ?? '',
      };
      final line = '\n'.allMatches(outside.substring(0, tag.start)).length + 1;
      final at = '$shown:$line';
      final region = attributes['region'];
      switch (tag[1]!) {
        case 'Source':
          if (attributes['path'] case final path?) {
            sources.add((name: p.normalize(path), region: region, at: at));
          } else {
            failures.add('$at: <Source> needs a path. (source)');
          }
        case 'Demo':
          if (attributes['id'] case final id?) {
            demos.add((name: id, region: region, at: at));
          } else {
            failures.add('$at: <Demo> needs an id. (demo)');
          }
        case 'Levels':
          for (final level in const ['stock', 'style', 'parts', 'raw']) {
            if (attributes[level] case final id?) {
              demos.add((name: id, region: null, at: at));
            }
          }
      }
    }
    return SitePage._(outside, fences, sources, demos, failures);
  }

  static final _open = RegExp(
    r'^((?:\s*>)*)(\s*)(`{3,}|~{3,})\s*([\w+-]*)([^`]*)$',
  );
  static final _nocheck = RegExp(
    r'''(?:^|\s)nocheck(?:=(?:"([^"]*)"|'([^']*)'))?''',
  );
  static final _tag = RegExp(
    r'''<(Source|Demo|Levels)\s((?:"[^"]*"|'[^']*'|[^"'>])*)>''',
  );
  static final _attribute = RegExp(
    r'''(\w+)=\{?(?:"([^"]*)"|'([^']*)')''',
  );

  static String _outdented(String line, int quotes, int indent) {
    var text = line;
    for (var i = 0; i < quotes; i++) {
      text = text.replaceFirst(RegExp(r'^\s*> ?'), '');
    }
    final blank = text.length - text.trimLeft().length;
    return text.substring(blank < indent ? blank : indent).trimRight();
  }

  /// The page without its fences.
  final String text;

  /// The Dart fences.
  final List<PageFence> fences;

  /// The files its `<Source>` tags show.
  final List<SiteReference> sources;

  /// The demos its `<Demo>` and `<Levels>` tags show.
  final List<SiteReference> demos;

  /// What is wrong with the page itself, as printed.
  final List<String> failures;

  /// Whether the page names the demo called [id].
  bool names(String id) =>
      RegExp('["\'`]${RegExp.escape(id)}(#[\\w-]+)?["\'`]').hasMatch(text);
}

/// What a tag shows: a file from the root of the checkout or the id of a
/// demo, the region if one is asked for, and where the tag stands.
typedef SiteReference = ({String name, String? region, String at});

/// A Dart fence of a page.
final class PageFence {
  /// The fence holding [sample], on the page failures call [shown].
  PageFence(this.sample, {required this.shown, this.nocheck});

  /// The fence's lines.
  final DocSample sample;

  /// The path of the page from the root of the checkout.
  final String shown;

  /// Why the fence need not compile; null when it must.
  final String? nocheck;

  /// The fence as written, but for spaces at the ends of lines, which the
  /// site drops.
  late final String text = sample.lines.join('\n');

  /// What the site finds the fence by.
  late final String hash = sha1.convert(utf8.encode(text)).toString();
}
