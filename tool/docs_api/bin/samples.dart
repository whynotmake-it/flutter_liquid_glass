import 'dart:io';
import 'dart:isolate';

import 'package:args/args.dart';
import 'package:docs_api/src/samples.dart';
import 'package:docs_api/src/samples_site.dart';
import 'package:glob/glob.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'site',
      help: 'The folder of the website.',
      defaultsTo: '../../website',
    )
    ..addOption(
      'out',
      help:
          'The JSON the site reads. With --only it is added to, and left '
          'alone when this is not given.',
    )
    ..addMultiOption(
      'only',
      splitCommas: false,
      valueHelp: 'glob',
      help:
          'Checks only the pages below src/content/docs a glob matches, '
          'with the demos and files they show; demos/<area>/<name> matches a '
          'demo. More globs may follow the first.',
    )
    ..addFlag('help', abbr: 'h', negatable: false);
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n\n${parser.usage}');
    exit(64);
  }
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }
  final site = SampleSite(Directory(options.option('site')!));
  final only = [...options.multiOption('only'), ...options.rest];
  final out = options.option('out');
  if (only.isEmpty && out == null ||
      options.multiOption('only').isEmpty && options.rest.isNotEmpty) {
    stderr.writeln('Give --out, --only or both.\n\n${parser.usage}');
    exit(64);
  }
  final watch = Stopwatch()..start();
  final report = await checkSamples(
    site,
    only: only.isEmpty ? null : [...only.map(Glob.new)],
    tool: await _toolSource(),
    onWait: () => stdout.writeln('Waiting for other runs of docs_api:samples.'),
  );
  if (out != null) writeSamples(report, site, out, merge: only.isNotEmpty);
  for (final reason in report.unchecked) {
    stdout.writeln('nocheck $reason');
  }
  report.failures.forEach(stderr.writeln);
  stdout.writeln(
    '${report.fences.length} fences, ${report.demos.length} demos, '
    '${report.sources.length} sources, ${report.unchecked.length} not '
    'checked, ${report.failures.length} failures; ${report.analyzed} '
    'resolved in ${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1)} s, '
    '${ProcessInfo.maxRss >> 20} MB at most.',
  );
  exit(report.failures.isEmpty ? 0 : 1);
}

/// The code that decides what is found in one sample. The rest of the tool
/// only chooses the samples and writes them down.
Future<String> _toolSource() async {
  final sources = StringBuffer();
  for (final (package, names) in const [
    (
      'docs_api',
      [
        'ids',
        'samples_analysis',
        'samples_links',
        'samples_units',
        'samples_views',
      ],
    ),
    ('api_listing', ['doc_samples', 'listing', 'package']),
  ]) {
    final lib = await Isolate.resolvePackageUri(Uri.parse('package:$package/'));
    for (final name in names) {
      sources.write(
        File.fromUri(lib!.resolve('src/$name.dart')).readAsStringSync(),
      );
    }
  }
  return sources.toString();
}
