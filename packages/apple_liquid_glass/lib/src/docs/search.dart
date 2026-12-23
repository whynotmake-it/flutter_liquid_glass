/// Full text search over the documentation's sections and the public names.
library;

import 'dart:math' as math;

/// Something a search can find: words with the weight each carries.
class SearchEntry<T>(
  /// What it stands for.
  final T target,

  /// Its texts, each with how much a word in it counts.
  List<(String, double)> texts,
) {
  /// Creates an entry that the words of [texts] lead to.
  this;

  final Map<String, double> _weights = _weigh(texts);

  late final double _length = _weights.values.fold(0, (sum, own) => sum + own);

  static Map<String, double> _weigh(List<(String, double)> texts) {
    final weights = <String, double>{};
    for (final (text, weight) in texts) {
      for (final word in searchWordsOf(text)) {
        weights[word] = (weights[word] ?? 0) + weight;
      }
    }
    return weights;
  }
}

/// The [entries] that hold the words of [query], the best first, each with
/// its score.
List<(T, double)> search<T>(String query, List<SearchEntry<T>> entries) {
  final wanted = searchWordsOf(query).toSet();
  if (wanted.isEmpty || entries.isEmpty) return [];
  final mean =
      entries.fold<double>(0, (sum, entry) => sum + entry._length) /
      entries.length;
  final rarity = <String, double>{
    for (final word in wanted)
      word: _rarityOf(
        entries.where((entry) => entry._weights.containsKey(word)).length,
        entries.length,
      ),
  };
  final whole = rarity.values.fold<double>(0, (sum, own) => sum + own);
  final found = <(T, double)>[];
  for (final entry in entries) {
    var score = 0.0;
    var covered = 0.0;
    for (final word in wanted) {
      final weight = entry._weights[word];
      if (weight == null) continue;
      covered += rarity[word]!;
      score +=
          rarity[word]! *
          weight *
          (_saturation + 1) /
          (weight +
              _saturation *
                  (1 - _lengthShare + _lengthShare * entry._length / mean));
    }
    if (score > 0) found.add((entry.target, score * covered / whole));
  }
  return found..sort((a, b) => b.$2.compareTo(a.$2));
}

/// BM25's usual constants: how soon another occurrence stops counting, and
/// how much a long text is held back.
const _saturation = 1.2;
const _lengthShare = 0.6;

double _rarityOf(int holding, int all) =>
    math.log(1 + (all - holding + 0.5) / (holding + 0.5));

/// The words of [text] as the search compares them: lower case, without their
/// endings, a name in camel case whole and in its parts.
Iterable<String> searchWordsOf(String text) sync* {
  for (final match in _word.allMatches(text)) {
    final word = match.group(0)!;
    final parts = [
      for (final part in _part.allMatches(word)) part.group(0)!.toLowerCase(),
    ];
    if (parts.length > 1) yield word.toLowerCase();
    for (final part in parts) {
      if (!_common.contains(part)) yield _stemOf(part);
    }
  }
}

final _word = RegExp('[A-Za-z0-9]+');
final _part = RegExp('[A-Z]+(?![a-z])|[A-Z]?[a-z]+|[0-9]+');

String _stemOf(String word) {
  var stem = word;
  for (final ending in const ['ing', 'ed', 'es', 's']) {
    if (stem.endsWith(ending) &&
        !stem.endsWith('ss') &&
        stem.length - ending.length >= 3) {
      stem = stem.substring(0, stem.length - ending.length);
      break;
    }
  }
  if (stem.length > 3 && stem.endsWith('e')) {
    stem = stem.substring(0, stem.length - 1);
  }
  final last = stem.length - 1;
  if (last > 2 && stem[last] == stem[last - 1]) stem = stem.substring(0, last);
  return stem;
}

const _common = {
  'a',
  'an',
  'and',
  'are',
  'as',
  'at',
  'be',
  'by',
  'can',
  'do',
  'does',
  'for', //
  'from', 'get', 'how', 'i', 'if', 'in', 'into', 'is', 'it', 'its', 'my', 'of',
  'on', 'or', 'that', 'the', 'this', 'to', 'use', 'what', 'when', 'where',
  'which', 'with', 'you', 'your',
};

/// The [names] by how much of their spelling they share with [word], the
/// closest first.
List<String> nearest(String word, Iterable<String> names) {
  final wanted = _pairsOf(word);
  double likenessOf(String name) {
    final own = _pairsOf(name);
    final shared = own.intersection(wanted).length;
    return 2 * shared / (own.length + wanted.length);
  }

  final likeness = {for (final name in names) name: likenessOf(name)};
  return likeness.keys.toList()
    ..sort((a, b) => likeness[b]!.compareTo(likeness[a]!));
}

Set<String> _pairsOf(String name) => {
  for (var at = 0; at < name.length - 1; at++)
    name.substring(at, at + 2).toLowerCase(),
};
