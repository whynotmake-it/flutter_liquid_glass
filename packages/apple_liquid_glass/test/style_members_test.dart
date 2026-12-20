import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every style has its merge, lerp, == and hashCode written by '
      'glass_style_generator', () {
    final header = RegExp(r'\nclass (?:const )?(\w+)(?:<[^>{(]*>)?');
    final supertype = RegExp(r'^\s*extends (\w+)(?:<[^>{]*>)?([^{]*)$');
    final classes = <String, (String, String)>{};
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final match in header.allMatches(source)) {
        // A primary constructor's parameters stand between the name and
        // the supertype.
        var end = match.end;
        if (source.startsWith('(', end)) end = _closing(source, end) + 1;
        final rest = source.substring(end, source.indexOf('{', end));
        if (supertype.firstMatch(rest) case final declared?) {
          classes[match.group(1)!] = (declared.group(1)!, declared.group(2)!);
        }
      }
    }
    bool isStyle(String name) {
      final supertype = classes[name]?.$1;
      return supertype == 'GlassStyle' ||
          (supertype != null && isStyle(supertype));
    }

    final styles = [
      for (final name in classes.keys)
        if (isStyle(name)) name,
    ];
    expect(styles, containsAll(['GlassButtonStyle', 'GlassSwitchStyle']));
    expect(
      [
        for (final name in styles)
          if (!classes[name]!.$2.contains('_\$$name')) name,
      ],
      isEmpty,
    );
  });
}

int _closing(String source, int open) {
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '(') depth++;
    if (source[i] == ')' && --depth == 0) return i;
  }
  return source.length;
}
