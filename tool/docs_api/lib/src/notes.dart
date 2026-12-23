/// [doc] without what only the packages' authors can use: the pages of their
/// private measurement notes it cites, as in `Measured (slider passport,
/// "Pull")`, and the mark `NEAR`, which reads as "approximate".
///
/// What else the parentheses of a citation say stays. A sentence that names
/// the notes outside parentheses goes.
String withoutPrivateNotes(String doc) {
  if (!doc.contains(_notes) && !doc.contains(_near)) return doc;
  final text = _withoutCitations(doc).replaceAll(_naming, '');
  return text.replaceAllMapped(_near, (match) {
    final before = text.substring(0, match.start).trimRight();
    final word = before.isEmpty || _ended.hasMatch(before)
        ? 'Approximate'
        : 'approximate';
    return match[1] == null ? word : "$word, the library's own";
  });
}

final _notes = RegExp(r'\bpassports?\b');
final _near = RegExp(r'\bNEAR\b(, ours)?');
final _ended = RegExp(r'[.:]$|\n\s*$');
final _naming = RegExp(
  r'(?<=^|[.:]\s|\n\n)[A-Z](?:[^.\n]|\.(?!\s)|\n(?!\n))*\bpassports?\b'
  r'(?:[^.\n]|\.(?!\s)|\n(?!\n))*\.(?:\s|$)',
);

String _withoutCitations(String doc) {
  final out = StringBuffer();
  var from = 0;
  for (var at = doc.indexOf('('); at >= 0; at = doc.indexOf('(', at + 1)) {
    if (at < from) continue;
    final end = _closing(doc, at);
    if (end == null) continue;
    final inside = doc.substring(at + 1, end);
    if (!inside.contains(_notes)) continue;
    final kept = [
      for (final part in _split(inside, ';'))
        if (_uncited(part) case final said when said.isNotEmpty) said,
    ].join('; ');
    final before = doc.substring(from, at);
    out.write(kept.isEmpty ? before.replaceFirst(_gap, '') : '$before($kept)');
    from = end + 1;
  }
  out.write(doc.substring(from));
  return out.toString();
}

final _gap = RegExp(r'(?<!\n) *\n? *$');

/// What [part] of a citation says before it names the notes.
String _uncited(String part) {
  if (!part.contains(_notes)) return part.trim();
  return _split(
    part,
    ',',
  ).takeWhile((said) => !said.contains(_notes)).join(',').trim();
}

/// Where the parenthesis that opens at [open] closes in its paragraph.
int? _closing(String doc, int open) {
  var depth = 0;
  for (var at = open; at < doc.length; at++) {
    switch (doc[at]) {
      case '(':
        depth++;
      case ')':
        if (--depth == 0) return at;
      case '\n' when doc.startsWith('\n\n', at):
        return null;
    }
  }
  return null;
}

/// [text] cut at each [mark] outside its quotes and parentheses.
List<String> _split(String text, String mark) {
  final parts = <String>[];
  var depth = 0;
  var quoted = false;
  var from = 0;
  for (var at = 0; at < text.length; at++) {
    switch (text[at]) {
      case '"':
        quoted = !quoted;
      case '(' when !quoted:
        depth++;
      case ')' when !quoted:
        depth--;
      case final sign when sign == mark && !quoted && depth == 0:
        parts.add(text.substring(from, at));
        from = at + 1;
    }
  }
  return parts..add(text.substring(from));
}
