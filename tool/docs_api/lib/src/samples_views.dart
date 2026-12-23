import 'dart:math' as math;

import 'package:docs_api/src/samples_links.dart';

/// A line a view shows: where its text starts in the analyzed source, and
/// that text.
typedef ViewLine = ({int offset, String text});

/// Characters of a source, the end excluded.
typedef SourceSpan = ({int start, int end});

/// What is wrong at a line of a file, from 1.
typedef SourceFailure = ({int line, String message});

/// Dart as the site shows it, and where its identifiers lead.
final class SampleView {
  /// [text] with its [links].
  const SampleView(this.text, this.links, {this.startLine});

  /// The view of [lines], with those of the source's [links] it shows. The
  /// links are sorted by offset.
  factory SampleView.of(
    List<ViewLine> lines,
    List<SampleLink> links, {
    int? startLine,
  }) {
    final shown = <SampleLink>[];
    var at = 0;
    for (final (:offset, :text) in lines) {
      final end = offset + text.length;
      for (var i = _firstFrom(links, offset); i < links.length; i++) {
        final link = links[i];
        if (link.start >= end) break;
        if (link.end <= end) shown.add(link.movedBy(at - offset));
      }
      at += text.length + 1;
    }
    return SampleView(
      [for (final line in lines) line.text].join('\n'),
      shown,
      startLine: startLine,
    );
  }

  /// The view [toJson] wrote.
  factory SampleView.fromJson(Map<String, Object?> json) => SampleView(
    json['text']! as String,
    [
      for (final link in json['links']! as List<Object?>)
        SampleLink.fromJson(link! as List<Object?>),
    ],
    startLine: json['startLine'] as int?,
  );

  /// The text shown.
  final String text;

  /// The links, with offsets into [text].
  final List<SampleLink> links;

  /// The line of its file the view starts at, from 1; null for a view that
  /// is not of a file.
  final int? startLine;

  /// The view as the site reads it.
  Map<String, Object?> toJson() => {
    'text': text,
    'links': [for (final link in links) link.toJson()],
    'startLine': ?startLine,
  };
}

int _firstFrom(List<SampleLink> links, int offset) {
  var low = 0;
  var high = links.length;
  while (low < high) {
    final middle = (low + high) ~/ 2;
    if (links[middle].start < offset) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  return low;
}

/// The parts of a Dart file its `#docregion` markers name.
final class SourceRegions {
  SourceRegions._(
    this._lines,
    this._offsets,
    this._markers,
    this._regions,
    this.failures,
  );

  /// Reads the markers of [source]: `// #docregion <name>` and
  /// `// #enddocregion <name>`, the name left out for the file's one unnamed
  /// region, several names set apart by commas.
  factory SourceRegions.of(String source) {
    final lines = source.split('\n');
    final offsets = <int>[];
    var offset = 0;
    for (final line in lines) {
      offsets.add(offset);
      offset += line.length + 1;
    }
    final markers = <int>{};
    final regions = <String, List<int>>{};
    final open = <String, int>{};
    final failures = <SourceFailure>[];
    for (final (index, line) in lines.indexed) {
      final marker = _marker.firstMatch(line);
      if (marker == null) {
        for (final name in open.keys) {
          regions[name]!.add(index);
        }
        continue;
      }
      markers.add(index);
      final written = marker[2]!.trim();
      final names = written.isEmpty ? [''] : written.split(RegExp(r'[\s,]+'));
      for (final name in names) {
        if (marker[1] != null) {
          if (open.remove(name) == null) {
            failures.add((
              line: index + 1,
              message: 'No region "$name" is open here. (docregion)',
            ));
          }
          continue;
        }
        if (open.containsKey(name)) {
          failures.add((
            line: index + 1,
            message: 'The region "$name" is already open. (docregion)',
          ));
        }
        open[name] = index;
        regions.putIfAbsent(name, () => []);
      }
    }
    for (final MapEntry(key: name, value: index) in open.entries) {
      failures.add((
        line: index + 1,
        message: 'The region "$name" has no #enddocregion. (docregion)',
      ));
    }
    return SourceRegions._(lines, offsets, markers, regions, failures);
  }

  static final _marker = RegExp(r'^\s*(?://|#)\s*#(end)?docregion\b(.*)$');

  final List<String> _lines;
  final List<int> _offsets;
  final Set<int> _markers;
  final Map<String, List<int>> _regions;

  /// The markers that do not pair up.
  final List<SourceFailure> failures;

  /// The names of the regions but the unnamed one.
  Iterable<String> get names => _regions.keys.where((name) => name.isNotEmpty);

  /// Whether the file has the region called [name], empty for the unnamed
  /// one.
  bool has(String name) => _regions.containsKey(name);

  /// The region called [name], its parts joined.
  SampleView region(String name, List<SampleLink> links) =>
      _view(_regions[name]!, links);

  /// The whole file without its markers and the lines of [dropped].
  SampleView whole(
    List<SampleLink> links, {
    List<SourceSpan> dropped = const [],
  }) {
    final shown = <int>[];
    var cut = false;
    for (final (index, line) in _lines.indexed) {
      final start = _offsets[index];
      if (_markers.contains(index) ||
          dropped.any(
            (span) => start < span.end && start + line.length > span.start,
          )) {
        cut = true;
        continue;
      }
      final blank = _isBlank(index);
      if (blank && cut && (shown.isEmpty || _isBlank(shown.last))) continue;
      cut = cut && blank;
      shown.add(index);
    }
    return _view(shown, links);
  }

  bool _isBlank(int index) => _lines[index].trim().isEmpty;

  SampleView _view(List<int> indexes, List<SampleLink> links) {
    final from = indexes.indexWhere((index) => !_isBlank(index));
    if (from < 0) return const SampleView('', []);
    final to = indexes.lastIndexWhere((index) => !_isBlank(index));
    final shown = indexes.sublist(from, to + 1);
    final indent = [
      for (final index in shown)
        if (!_isBlank(index))
          _lines[index].length - _lines[index].trimLeft().length,
    ].reduce(math.min);
    return SampleView.of(
      [
        for (final index in shown)
          if (_isBlank(index))
            (offset: _offsets[index], text: '')
          else
            (
              offset: _offsets[index] + indent,
              text: _lines[index].substring(indent),
            ),
      ],
      links,
      startLine: shown.first + 1,
    );
  }
}
