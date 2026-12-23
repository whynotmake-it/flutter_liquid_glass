import 'dart:io';
import 'dart:isolate';

import 'package:apple_liquid_glass/src/docs/command.dart';

Future<void> main(List<String> arguments) async {
  final home = await _folderOf('apple_liquid_glass');
  final answer = StringBuffer();
  final command = docsCommandOf(
    home!,
    out: answer,
    err: stderr,
    neighbours: {
      for (final name in const [
        'liquid_glass_renderer',
        'apple_liquid_glass_test',
      ])
        name: ?await _folderOf(name),
    },
  );
  exitCode = command.run(arguments);
  await _print('$answer');
}

/// Prints [answer], whose reader may have enough before its end, as `head`
/// does.
Future<void> _print(String answer) async {
  stdout.done.ignore();
  try {
    stdout.write(answer);
    await stdout.flush();
  } on FileSystemException {
    return;
  }
}

Future<Directory?> _folderOf(String package) async {
  final lib = await Isolate.resolvePackageUri(Uri.parse('package:$package/'));
  return lib == null ? null : Directory.fromUri(lib.resolve('../'));
}
