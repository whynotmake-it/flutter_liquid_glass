/// The pages of the documentation, read from the Markdown files that ship
/// with the package.
library;

import 'dart:io';

/// A page: a component, a guide or a recipe.
class DocPage({
  /// Its address, as in `widgets/switch`.
  required final String slug,

  /// The part of the documentation it belongs to.
  required final String group,

  /// What it is about, in a sentence or two.
  required final String description,

  /// What it is called.
  required final String title,

  /// What else people call it, names of Material and Cupertino among them.
  required final List<String> words,

  /// The public names it explains.
  required final List<String> names,

  /// The page as Markdown.
  required final String text,
}) {
  /// Creates the page at [slug].
  this;

  /// The opening and the parts under each heading, in order.
  late final List<DocSection> sections = _sectionsOf(text);

  /// The part under the heading [anchor] with the headings below it, null
  /// where the page has none of that name.
  String? sectionText(String anchor) {
    final first = sections.indexWhere((section) => section.anchor == anchor);
    if (first < 0) return null;
    final rest = sections.skip(first + 1);
    return [
      sections[first],
      ...rest.takeWhile((section) => section.level > sections[first].level),
    ].map((section) => section.text).join('\n\n');
  }
}

/// The text under one heading, up to the next one.
class DocSection({
  /// The heading as the site links to it, empty for the page's opening.
  required final String anchor,

  /// The heading itself.
  required final String title,

  /// How deep the heading is: 1 for the page's own.
  required final int level,

  /// The heading and what follows it.
  required final String text,
}) {
  /// Creates the section under the heading [title].
  this;
}

/// The documentation in the folder [root].
class DocPages(
  /// The folder that holds `index.md` and `pages/`.
  final Directory root,
) {
  /// Reads the pages in [root] once they are asked for.
  this;

  /// Every page, in the order of the contents.
  late final List<DocPage> all = _readAll();

  /// The page at [slug] or, where only one page ends in it, the one that
  /// does: `switch` is `widgets/switch`.
  DocPage? find(String slug) {
    final wanted = slug.toLowerCase().replaceAll(RegExp(r'^/|/$|\.md$'), '');
    final exact = all.where((page) => page.slug == wanted);
    if (exact.isNotEmpty) return exact.first;
    final ending = all.where((page) => page.slug.endsWith('/$wanted'));
    return ending.length == 1 ? ending.first : null;
  }

  /// The page that explains the public name [name].
  DocPage? about(String name) =>
      all.where((page) => page.names.contains(name)).firstOrNull;

  /// The pages that stand for [word], a name of another library.
  List<DocPage> standingFor(String word) => [
    for (final page in all)
      if (page.words.any((own) => own.toLowerCase() == word.toLowerCase()))
        page,
  ];

  List<DocPage> _readAll() {
    final pages = <DocPage>[];
    var group = '';
    final index = File.fromUri(root.uri.resolve('index.md'));
    for (final line in index.readAsLinesSync()) {
      if (line.startsWith('## ')) group = line.substring(3);
      final entry = _entry.firstMatch(line);
      if (entry == null) continue;
      final source = File.fromUri(
        root.uri.resolve(entry.group(2)!),
      ).readAsStringSync();
      final head = _head.firstMatch(source)!;
      String? given(String key) => RegExp(
        '^$key: (.*)\$',
        multiLine: true,
      ).firstMatch(head.group(1)!)?.group(1);
      final title = given('title')!;
      pages.add(
        DocPage(
          slug: entry.group(1)!,
          group: group,
          title: title,
          description: entry.group(3)!.substring('$title. '.length),
          words: given('words')?.split(', ') ?? const [],
          names: given('names')?.split(', ') ?? const [],
          text: source.substring(head.end).trim(),
        ),
      );
    }
    return pages;
  }

  static final _entry = RegExp(r'^- \[([^\]]+)\]\(([^)]+)\): (.*)$');
  static final _head = RegExp(r'^---\n([\s\S]*?)\n---\n');
}

final _heading = RegExp(r'^(#{1,6}) (.+)$');

List<DocSection> _sectionsOf(String text) {
  final sections = <DocSection>[];
  final taken = <String, int>{};
  var lines = <String>[];
  var (title, level, anchor) = ('', 1, '');
  void close() {
    final body = lines.join('\n').trim();
    if (body.isEmpty) return;
    sections.add(
      DocSection(anchor: anchor, title: title, level: level, text: body),
    );
  }

  var isCode = false;
  for (final line in text.split('\n')) {
    if (line.trimLeft().startsWith('```')) isCode = !isCode;
    final heading = isCode ? null : _heading.firstMatch(line);
    if (heading != null) {
      close();
      lines = [];
      title = heading.group(2)!.replaceAll('`', '');
      level = heading.group(1)!.length;
      anchor = level == 1 ? '' : _anchorOf(title, taken);
    }
    lines.add(line);
  }
  close();
  return sections;
}

String _anchorOf(String title, Map<String, int> taken) {
  final plain = title
      .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m.group(1)!)
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s_-]', unicode: true), '')
      .replaceAll(' ', '-');
  final times = taken.update(plain, (count) => count + 1, ifAbsent: () => 0);
  return times == 0 ? plain : '$plain-$times';
}
