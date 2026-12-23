import 'dart:io';

import 'package:jnigen/jnigen.dart';

/// The Android classes the system edit menu calls, and the members of each it
/// calls: every other class and member is left out of the bindings. A
/// constructor is `new`.
const _members = <String, Set<String>>{
  'android.view.ActionMode': {
    'finish',
    'invalidate',
    'invalidateContentRect',
    'TYPE_FLOATING',
  },
  r'android.view.ActionMode$Callback': {
    'onCreateActionMode',
    'onPrepareActionMode',
    'onActionItemClicked',
    'onDestroyActionMode',
  },
  'android.view.Menu': {'add', 'clear', 'NONE'},
  'android.view.MenuItem': {'getItemId'},
  'android.view.View': {
    'new',
    'startActionMode',
    'layout',
    'setX',
    'setY',
    'getLayoutParams',
    'setLayoutParams',
    'setImportantForAccessibility',
    'IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS',
  },
  'android.view.ViewGroup': {
    'addView',
    'removeView',
    'getChildCount',
    'getChildAt',
  },
  r'android.view.ViewGroup$LayoutParams': {'new', 'width', 'height'},
  'android.app.Activity': {'getWindow'},
  'android.view.Window': {'getDecorView'},
  'android.os.Looper': {'getMainLooper', 'isCurrentThread'},
  'android.content.Context': {},
  'android.R': {},
  r'android.R$string': {'cut', 'copy', 'paste', 'selectAll'},
};

/// The SDK whose android.jar the bindings are read from.
const _sdkVersion = 36;

const _bindings = 'lib/src/foundation/android.g.dart';

/// Writes the bindings of the Android system edit menu from the Android SDK
/// that `ANDROID_HOME` names, or the one Android Studio installs on a Mac.
Future<void> main() async {
  final root = Platform.script.resolve('../');
  final home =
      Platform.environment['ANDROID_HOME'] ??
      '${Platform.environment['HOME']}/Library/Android/sdk';
  String? owner;
  await JniGenerator(
    input: Input(
      classes: [
        for (final name in _members.keys)
          if (!name.contains(r'$')) name,
      ],
      androidSdk: AndroidSdk(
        versions: const [_sdkVersion],
        sdkRoot: Uri.directory(home),
      ),
    ),
    output: Output(
      dart: DartOutput(
        path: root.resolve(_bindings),
        structure: OutputStructure.singleFile,
      ),
    ),
    visitors: [
      Visitor(
        classDecl: (c) {
          owner = c.binaryName;
          c.isIncluded = _members.containsKey(c.binaryName);
        },
        method: (m) => m.isIncluded = _members[owner]!.contains(
          m.isConstructor ? 'new' : m.originalName,
        ),
        field: (f) => f.isIncluded = _members[owner]!.contains(f.originalName),
      ),
    ],
  ).generate();
  // analysis_options.yaml excludes the bindings, so jnigen's lines that turn
  // the lints off go.
  final file = File.fromUri(root.resolve(_bindings));
  final lines = file.readAsLinesSync().where(
    (line) => !line.startsWith('// ignore_for_file:'),
  );
  file.writeAsStringSync('${lines.join('\n')}\n');
  await Process.run(Platform.resolvedExecutable, ['format', file.path]);
}
