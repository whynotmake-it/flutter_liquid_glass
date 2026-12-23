import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _update = Platform.environment['UPDATE_COST'] == '1';

/// A table of counts a test file measures, one row per name, held in the
/// file at [path] under [header]: when the file's tests end, [check] fails
/// on any row that differs from the file, up or down, until it is written
/// again with UPDATE_COST=1. A missing file fails too; a table is never
/// written silently.
final class CountTable(
  /// The table's file, from the package's root.
  final String path, {

  /// The lines that say what the columns count, without their `# `.
  required final List<String> header,
}) {
  final Map<String, String> _rows = {};

  /// Records [row], the counts measured for [name].
  void operator []=(String name, String row) => _rows[name] = row;

  /// The file's text: [header], how to rewrite it, and the rows sorted.
  String get text {
    final rows = [
      for (final MapEntry(:key, :value) in _rows.entries) '$key $value',
    ]..sort();
    return [
      for (final line in header) '# $line',
      '# Rewrite with UPDATE_COST=1 when a change in cost is meant.',
      ...rows,
      '',
    ].join('\n');
  }

  /// Compares the rows recorded with the file, or writes the file under
  /// UPDATE_COST=1; given to `tearDownAll`.
  void check() {
    final file = File(path);
    final now = text;
    if (_update) {
      file.writeAsStringSync(now);
      return;
    }
    if (!file.existsSync()) {
      fail('$path is missing; write it with UPDATE_COST=1 and commit it.');
    }
    final was = file.readAsStringSync();
    if (was == now) return;
    final kept = was.split('\n').toSet();
    final made = now.split('\n').toSet();
    fail(
      '$path changed; if that is meant, run with UPDATE_COST=1 and commit '
      'it.\n'
      'was:\n  ${kept.difference(made).join('\n  ')}\n'
      'now:\n  ${made.difference(kept).join('\n  ')}',
    );
  }
}
