import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:docs_api/src/api.dart';

/// Writes the public API of the documented packages as the JSON the site
/// reads.
Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'root',
      defaultsTo: '../..',
      help: 'The checkout that holds packages/.',
    )
    ..addOption(
      'out',
      defaultsTo: '../../website/src/generated/api.json',
      help: 'The file to write.',
    )
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Shows this text.');
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n\n${parser.usage}');
    exitCode = 64;
    return;
  }
  if (options.flag('help')) {
    stdout.writeln('dart run docs_api:api [options]\n\n${parser.usage}');
    return;
  }
  final watch = Stopwatch()..start();
  final docs = await readApi(Directory(options.option('root')!));
  final out = File(options.option('out')!);
  out.parent.createSync(recursive: true);
  final draft = File('${out.path}.tmp');
  draft.writeAsStringSync(_lines(docs.json));
  draft.renameSync(out.path);
  final report = File('.dart_tool/docs_api/report.txt');
  report.parent.createSync(recursive: true);
  report.writeAsStringSync(_report(docs));
  for (final MapEntry(key: package, value: kinds) in docs.counts.entries) {
    final total = kinds.values.fold(0, (sum, count) => sum + count);
    final list = [
      for (final MapEntry(key: kind, value: count) in kinds.entries)
        '$count $kind',
    ];
    stdout.writeln('$package: $total symbols (${list.join(', ')})');
  }
  final missing = [
    for (final MapEntry(key: kind, value: names) in docs.undocumented.entries)
      '${names.length} ${kind}s',
  ];
  stdout.writeln('Without docs: ${missing.join(', ')}');
  stdout.writeln('References that link nowhere: ${docs.problems.length}');
  stdout.writeln(
    'Wrote ${out.path} (${out.lengthSync() ~/ 1024} KB) and ${report.path} '
    'in ${watch.elapsed.inSeconds} s',
  );
}

/// [json] with each symbol on a line of its own, so a diff names the symbols
/// that changed.
String _lines(Map<String, Object?> json) {
  final symbols = json['symbols']! as Map<String, Object?>;
  final head = [
    for (final MapEntry(:key, :value) in json.entries)
      if (key != 'symbols') '${jsonEncode(key)}:${jsonEncode(value)}',
  ];
  final body = [
    for (final MapEntry(:key, :value) in symbols.entries)
      '${jsonEncode(key)}:${jsonEncode(value)}',
  ];
  return '{${head.join(',\n')},\n"symbols":{\n${body.join(',\n')}\n}}\n';
}

String _report(ApiDocs docs) {
  final out = StringBuffer();
  out.writeln('# References that link nowhere: ${docs.problems.length}');
  docs.problems.forEach(out.writeln);
  for (final MapEntry(key: kind, value: names) in docs.undocumented.entries) {
    out.writeln('\n# ${kind}s without docs: ${names.length}');
    names.forEach(out.writeln);
  }
  return '$out';
}
