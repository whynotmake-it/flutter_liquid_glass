import 'dart:convert';
import 'dart:io';

import 'package:api_listing/src/doc_samples.dart';
import 'package:docs_api/src/samples_analysis.dart';
import 'package:docs_api/src/samples_cache.dart';
import 'package:docs_api/src/samples_site.dart';
import 'package:docs_api/src/samples_units.dart';
import 'package:glob/glob.dart';
import 'package:path/path.dart' as p;

/// How many runs resolve samples at the same time; more wait.
const analysisSlots = 3;

/// What a run found on the site.
final class SamplesReport {
  /// A report of one run.
  const SamplesReport({
    required this.fences,
    required this.demos,
    required this.sources,
    required this.texts,
    required this.failures,
    required this.unchecked,
    required this.analyzed,
  });

  /// The fences by the sha1 of their text.
  final Map<String, Object?> fences;

  /// The demos by id.
  final Map<String, Object?> demos;

  /// The files shown, by `<path>` or `<path>#<region>`.
  final Map<String, Object?> sources;

  /// The text the run read of each file it shows, by its path from the root of
  /// the checkout.
  final Map<String, String> texts;

  /// Each failure as `<file>:<line>: <message> (<code>)`.
  final List<String> failures;

  /// The fences that need not compile, as `<file>:<line>: <reason>`.
  final List<String> unchecked;

  /// How many fences and files were resolved, not read from the cache.
  final int analyzed;

  /// What the site reads.
  Map<String, Object?> toJson() => {
    'fences': fences,
    'demos': demos,
    'sources': sources,
  };
}

/// Resolves the Dart fences of [site]'s pages, its demos and the files its
/// pages show against the documented packages.
///
/// [only] limits the run to the pages one of it matches, with the demos and
/// files they show, and to the demos one matches as `demos/<area>/<name>`. [tool] is
/// the source of this tool: what earlier versions of it found is not reused.
/// [onWait] is called when the run has to wait for others.
Future<SamplesReport> checkSamples(
  SampleSite site, {
  List<Glob>? only,
  String tool = '',
  void Function()? onWait,
}) async {
  final pages = site.readPages(only: only);
  final failures = [for (final page in pages) ...page.failures];
  final assumptions = DocSampleAssumptions.read(
    File(site.assumptions),
    name: site.shown(site.assumptions),
  );
  final fences = [for (final page in pages) ...page.fences];
  final named = {for (final fence in fences) fence.sample.file};
  if (only == null) {
    for (final section in assumptions.sections.keys) {
      if (!named.contains(section)) {
        failures.add(
          '${site.shown(site.assumptions)}: The section "# $section" names a '
          'page with no dart fence. (assume)',
        );
      }
    }
  }
  final pageOf = {for (final name in named) p.withoutExtension(name): name};
  for (final MapEntry(key: slug, value: path)
      in site.assumptionFiles().entries) {
    if (pageOf[slug] case final page?) {
      assumptions.addSection(page, File(path), name: site.shown(path));
    } else if (only == null) {
      failures.add(
        '${site.shown(path)}:1: No page "$slug" with a dart fence. (assume)',
      );
    }
  }
  final demos = {
    for (final MapEntry(key: id, value: path) in site.demoFiles().entries)
      if (only == null ||
          only.any((glob) => glob.matches('demos/$id')) ||
          pages.any((page) => page.names(id)))
        id: path,
  };
  final shown = <String, List<SiteReference>>{};
  for (final page in pages) {
    for (final source in page.sources) {
      final path = p.join(site.repo, source.name);
      if (p.isWithin(site.repo, path) && File(path).existsSync()) {
        shown.putIfAbsent(path, () => []).add(source);
      } else {
        failures.add('${source.at}: No file ${source.name}. (source)');
      }
    }
  }

  final texts = {
    for (final path in [...demos.values, ...shown.keys])
      site.shown(path): File(path).readAsStringSync(),
  };
  final cache = SampleCache(site.cache);
  final common = SamplePackages.read(_commonRoots(site));
  final packages = SamplePackages.read({
    ..._commonRoots(site),
    ..._rootsOf(shown.keys, site),
  });
  final scratch = p.join(cache.directory, 'fences');
  final imports = fenceImports(packages);
  final jobs = [
    for (final fence in fences)
      _Job(
        fence,
        (digests) => digests.of(
          p.join(scratch, 'fence.dart'),
          fence.text,
          parts: [
            for (final line in assumptions.linesFor(fence.sample.file))
              line.text,
            if (fence.nocheck != null) 'nocheck',
          ],
        ),
        (analysis) => analyzeFence(
          fence,
          analysis: analysis,
          scratch: scratch,
          imports: imports,
          assumptions: assumptions,
        ),
      ),
    for (final MapEntry(key: id, value: path) in demos.entries)
      _Job.file(id, path, texts, site, area: id.split('/').first),
    for (final path in shown.keys)
      if (p.extension(path) == '.dart') _Job.file(path, path, texts, site),
  ];
  final digests = SampleDigests(packages, common, tool, repo: site.repo);
  final reports = <Object, UnitReport>{};
  final waiting = <(_Job, String)>[];
  for (final job in jobs) {
    final key = job.key(digests);
    if (cache.read(key) case final held?) {
      reports[job.subject] = UnitReport.fromJson(held);
    } else {
      waiting.add((job, key));
    }
  }
  if (waiting.isNotEmpty) {
    await cache.inSlot(analysisSlots, onWait: onWait, () async {
      final analysis = await SampleAnalysis.open(
        packages: packages,
        scratch: scratch,
        summaries: cache.summaries,
        repo: site.repo,
      );
      try {
        for (final (job, _) in waiting) {
          reports[job.subject] = await job.run(analysis);
        }
      } finally {
        await analysis.close();
      }
      final now = SampleDigests(packages, common, tool, repo: site.repo);
      for (final (job, key) in waiting) {
        final report = reports[job.subject]!;
        if (report.failures.isEmpty && job.key(now) == key) {
          cache.write(key, report.toJson());
        }
      }
    });
  }
  for (final path in shown.keys) {
    if (p.extension(path) != '.dart') {
      reports[path] = readFile(
        texts[site.shown(path)]!,
        shown: site.shown(path),
      );
    }
  }
  for (final subject in [...fences, ...demos.keys, ...shown.keys]) {
    failures.addAll(reports[subject]!.failures);
  }

  final sources = <String, Object?>{};
  for (final MapEntry(key: path, value: references) in shown.entries) {
    for (final (name: file, :region, :at) in references) {
      final view =
          reports[path]!.views[region == null ? wholeView : regionView(region)];
      if (view == null) {
        failures.add('$at: $file has no region "$region". (source)');
      } else {
        sources[region == null ? file : '$file#$region'] = view.toJson();
      }
    }
  }
  for (final page in pages) {
    for (final (name: id, :region, :at) in page.demos) {
      final views = SampleSite.isDemo(id) ? reports[id]?.views : null;
      if (views == null) {
        failures.add('$at: No demo "$id". (demo)');
      } else if (region != null && !views.containsKey(regionView(region))) {
        failures.add('$at: The demo "$id" has no region "$region". (demo)');
      }
    }
  }
  if (only == null) cache.prune();
  return SamplesReport(
    fences: {
      for (final fence in fences)
        if (reports[fence]!.views[wholeView] case final view?)
          fence.hash: view.toJson(),
    },
    demos: {
      for (final MapEntry(key: id, value: path) in demos.entries)
        if (SampleSite.isDemo(id)) id: _demo(reports[id]!, site.shown(path)),
    },
    sources: sources,
    texts: texts,
    failures: {...failures}.toList(),
    unchecked: [
      for (final fence in fences)
        if (fence.nocheck case final reason?)
          '${fence.shown}:${fence.sample.line - 1}: $reason',
    ],
    analyzed: waiting.length,
  );
}

final class _Job {
  const _Job(this.subject, this.key, this.run);

  factory _Job.file(
    Object subject,
    String path,
    Map<String, String> texts,
    SampleSite site, {
    String? area,
  }) {
    final shown = site.shown(path);
    final text = texts[shown]!;
    return _Job(
      subject,
      (digests) => digests.of(path, text, parts: ['area $area']),
      (analysis) => analyzeFile(
        path,
        text,
        analysis: analysis,
        shown: shown,
        area: area,
      ),
    );
  }

  final Object subject;

  /// The digest of all the analysis reads. It is taken again afterwards: what
  /// another process changed meanwhile must not be kept under the first.
  final String Function(SampleDigests digests) key;

  final Future<UnitReport> Function(SampleAnalysis analysis) run;
}

List<String> _commonRoots(SampleSite site) {
  final tests = p.join(site.repo, 'packages', 'apple_liquid_glass_test');
  return [site.demoPackage, if (_isResolved(tests)) tests];
}

Set<String> _rootsOf(Iterable<String> files, SampleSite site) {
  final roots = <String>{};
  for (final file in files) {
    var folder = p.dirname(file);
    while (p.isWithin(site.repo, folder) && !_isResolved(folder)) {
      folder = p.dirname(folder);
    }
    if (p.isWithin(site.repo, folder)) roots.add(folder);
  }
  return roots;
}

bool _isResolved(String root) =>
    File(p.join(root, '.dart_tool', 'package_config.json')).existsSync();

Map<String, Object?> _demo(UnitReport report, String file) => {
  'code': report.views[codeView]!.toJson(),
  'regions': {
    for (final MapEntry(:key, :value) in report.views.entries)
      if (key.startsWith(regionView('')))
        key.substring(regionView('').length): value.toJson(),
  },
  'file': file,
  'full': report.views[wholeView]!.toJson(),
  'uses': report.uses,
};

/// Writes [report] of [site] to [out].
///
/// Other runs write there while one resolves, so what [out] has and [report]
/// lacks is kept: all of it with [merge], and without it what the site still
/// shows. A file that has changed since [report] read it leaves the entry
/// [out] has as it is.
void writeSamples(
  SamplesReport report,
  SampleSite site,
  String out, {
  bool merge = false,
}) {
  Directory(site.cache).createSync(recursive: true);
  final lock = File(p.join(site.cache, 'out.lock'));
  final locked = lock.openSync(mode: FileMode.append);
  try {
    locked.lockSync(FileLock.blockingExclusive);
    final before = File(out).existsSync()
        ? jsonDecode(File(out).readAsStringSync()) as Map<String, Object?>
        : const <String, Object?>{};
    final shown = merge ? null : _shown(site);
    final changed = {
      for (final MapEntry(key: path, value: text) in report.texts.entries)
        if (_textOf(p.join(site.repo, path)) != text) path,
    };
    writeWhole(
      out,
      jsonEncode({
        for (final MapEntry(key: kind, :value) in report.toJson().entries)
          kind: _joined(
            before[kind] as Map<String, Object?>? ?? const {},
            value! as Map<String, Object?>,
            isShown: (key) => shown == null || shown[kind]!.contains(key),
            isChanged: (key) => changed.contains(switch (kind) {
              'demos' => site.shown(p.join(site.demos, '$key.dart')),
              'sources' => key.split('#').first,
              _ => null,
            }),
          ),
      }),
    );
  } finally {
    locked.closeSync();
  }
}

Map<String, Object?> _joined(
  Map<String, Object?> before,
  Map<String, Object?> read, {
  required bool Function(String key) isShown,
  required bool Function(String key) isChanged,
}) => {
  for (final MapEntry(:key, :value) in before.entries)
    if (isShown(key)) key: value,
  for (final MapEntry(:key, :value) in read.entries)
    if (isShown(key) && !(before.containsKey(key) && isChanged(key)))
      key: value,
};

Map<String, Set<String>> _shown(SampleSite site) {
  final pages = site.readPages();
  return {
    'fences': {
      for (final page in pages)
        for (final fence in page.fences) fence.hash,
    },
    'demos': site.demoFiles().keys.toSet(),
    'sources': {
      for (final page in pages)
        for (final (:name, :region, at: _) in page.sources)
          if (region == null) name else '$name#$region',
    },
  };
}

String? _textOf(String path) {
  final file = File(path);
  return file.existsSync() ? file.readAsStringSync() : null;
}
