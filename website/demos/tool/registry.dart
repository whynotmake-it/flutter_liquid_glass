// Writes the maps of every demo: lib/registry.g.dart, which the web app
// shows, record/registry.g.dart, the scripts the tests play, and
// website/src/generated/demos.json, how each demo is staged, for the site to
// know its box before it is recorded.
//
//   dart run tool/registry.dart

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'src/demos.dart';

void main() {
  final count = writeRegistry();
  stdout.writeln('$count demos');
}

int writeRegistry({Iterable<String> without = const []}) {
  final ids = [
    for (final id in allDemos())
      if (!without.contains(id)) id,
  ];
  final scripted = [
    for (final id in ids)
      if (File(scriptFile(id)).existsSync()) id,
  ];
  writeWhole(p.join(root, 'lib', 'registry.g.dart'), '''
// Written by tool/registry.dart.

${[for (final (i, id) in ids.indexed) "import 'package:$package/demos/$id.dart' as d$i;"].join('\n')}
import 'package:$package/stage.dart';

/// Every demo of the site by its id.
final demos = <String, Demo>{
${[for (final (i, id) in ids.indexed) "  '$id': d$i.demo,"].join('\n')}
};
''');
  writeWhole(p.join(root, 'record', 'registry.g.dart'), '''
// Written by tool/registry.dart.

import 'package:$package/script.dart';

${[for (final (i, id) in scripted.indexed) "import '$id.dart' as s$i;"].join('\n')}

/// The scripts of the demos that have one.
final scripts = <String, Script>{
${[for (final (i, id) in scripted.indexed) "  '$id': s$i.script,"].join('\n')}
};
''');
  final staged = const JsonEncoder.withIndent('  ').convert([
    for (final id in ids)
      {'id': id, ..._stagingOf(id), 'video': scripted.contains(id)},
  ]);
  writeWhole(p.join(site, 'src', 'generated', 'demos.json'), '$staged\n');
  return ids.length;
}

/// What the `demo` of a file says of its box, with the defaults of
/// DemoFrame.
Map<String, Object?> _stagingOf(String id) {
  final source = File(demoFile(id)).readAsStringSync();
  final fields = _argumentsOf(source, source.lastIndexOf(' demo = '));
  final frame = _nameIn(fields['frame']) ?? 'stage';
  final (width, height) = _sizes[frame]!;
  return {
    'frame': frame,
    'width': num.tryParse(fields['width'] ?? '') ?? width,
    'height': num.tryParse(fields['height'] ?? '') ?? height,
    'zoom': num.tryParse(fields['zoom'] ?? '') ?? 1,
    'narrowest': num.tryParse(fields['narrowest'] ?? '') ?? 340,
    'brightness': _nameIn(fields['brightness']),
    'backdrop': _nameIn(fields['backdrop']) ?? 'page',
  };
}

final _sizes = {
  for (final match
      in RegExp(
        r'^  (\w+)\(\s*Size\((\d+), (\d+)\)',
        multiLine: true,
      ).allMatches(
        File(p.join(root, 'lib', 'src', 'stage', 'demo.dart'))
            .readAsStringSync(),
      ))
    match[1]!: (num.parse(match[2]!), num.parse(match[3]!)),
};

String? _nameIn(String? value) =>
    value == null ? null : RegExp(r'^\w+\.(\w+)').firstMatch(value)?[1];

/// The named arguments of the first call after [from], as source.
Map<String, String> _argumentsOf(String source, int from) {
  final open = source.indexOf('(', from);
  final arguments = <String>[];
  var depth = 0;
  var start = open + 1;
  for (var i = open; i < source.length; i++) {
    final char = source[i];
    if ('([{'.contains(char)) depth++;
    if (')]}'.contains(char)) depth--;
    if (depth == 0 || depth == 1 && char == ',') {
      arguments.add(source.substring(start, i).trim());
      start = i + 1;
    }
    if (depth == 0) break;
  }
  return {
    for (final argument in arguments)
      if (argument.indexOf(':') case final colon && > 0)
        argument.substring(0, colon): argument.substring(colon + 1).trim(),
  };
}
