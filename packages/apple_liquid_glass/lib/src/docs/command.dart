/// The `docs` command: the documentation of the installed packages, for a
/// person at a terminal and for a coding agent.
library;

import 'dart:io';

import 'package:apple_liquid_glass/src/docs/api.dart';
import 'package:apple_liquid_glass/src/docs/outline.dart';
import 'package:apple_liquid_glass/src/docs/pages.dart';
import 'package:apple_liquid_glass/src/docs/search.dart';

const _usage = '''
The documentation of apple_liquid_glass and liquid_glass_renderer, as installed here.

  dart run apple_liquid_glass:docs <command>

  search <words>          the sections and names that say most about the words
  show <page>[#section]   a page such as widgets/switch, or one section of it;
                          a long page shows its contents, --all shows it whole
  api <Name>[.member]     a class or function: its import, docs and signatures;
                          --short leaves the docs out
  list [words]            every page, or those of the groups the words name

A page, a name or a question also works without a command.''';

/// What an answer tells the shell.
const _found = 0;
const _notFound = 1;
const _misused = 64;

/// How many characters a page may have before `show` gives its contents
/// instead.
const _wholePage = 16000;

/// How much of what a search finds is shown.
const _shownPages = 5;
const _shownSections = 3;
const _shownNames = 5;

/// Answers questions about the packages from [pages] and [api].
class DocsCommand({
  /// The documentation's pages.
  required final DocPages pages,

  /// The packages' public names.
  required final PublicApi api,

  /// Where the answers go.
  required final StringSink out,

  /// Where complaints go.
  required final StringSink err,
}) {
  /// Creates the command over [pages] and [api].
  this;

  /// Runs the command line [arguments] and returns its exit code.
  int run(List<String> arguments) {
    final words = [
      for (final argument in arguments)
        if (!argument.startsWith('-')) argument,
    ];
    final flags = {...arguments.where((one) => one.startsWith('-'))};
    final unknown = flags.difference({'--all', '--short', '--help', '-h'});
    if (unknown.isNotEmpty) {
      err.writeln('There is no option ${unknown.join(', ')}.\n\n$_usage');
      return _misused;
    }
    if (words.isEmpty || flags.contains('--help') || flags.contains('-h')) {
      out.writeln(_usage);
      return _found;
    }
    final rest = words.skip(1).toList();
    final isWhole = flags.contains('--all');
    if (words.first == 'list') return _list(rest);
    if (!const {'search', 'show', 'api'}.contains(words.first)) {
      return _guess(words, isWhole: isWhole);
    }
    if (rest.isEmpty) {
      err.writeln('${words.first} what?\n\n$_usage');
      return _misused;
    }
    return switch (words.first) {
      'search' => _search(rest.join(' ')),
      'show' => _each(rest, (word) => _show(word, isWhole: isWhole)),
      _ => _each(
        rest,
        (word) => _describe(word, isShort: flags.contains('--short')),
      ),
    };
  }

  int _each(List<String> words, int Function(String word) answer) {
    var code = _found;
    for (final (index, word) in words.indexed) {
      if (index > 0) out.writeln('\n---\n');
      final own = answer(word);
      if (own != _found) code = own;
    }
    return code;
  }

  int _guess(List<String> words, {required bool isWhole}) {
    if (words case [final word]) {
      if (_pageOf(word) != null) return _show(word, isWhole: isWhole);
      final name = word.split('.').first;
      if (_className.hasMatch(name) || api.find(name) != null) {
        return _describe(word);
      }
    }
    return _search(words.join(' '));
  }

  static final _className = RegExp(r'^[A-Z][a-z]+[A-Z]\w*$');

  DocPage? _pageOf(String word) => pages.find(word.split('#').first);

  int _list(List<String> words) {
    final groups = <String, List<DocPage>>{};
    for (final page in pages.all) {
      groups.putIfAbsent(page.group, () => []).add(page);
    }
    if (words.isEmpty) {
      for (final MapEntry(key: group, value: all) in groups.entries) {
        out.writeln('$group\n  ${all.map((page) => page.slug).join(' ')}');
      }
      return _found;
    }
    final wanted = searchWordsOf(words.join(' ')).toSet();
    final chosen = groups.entries.where(
      (entry) =>
          searchWordsOf(entry.key).toSet().containsAll(wanted) ||
          entry.value.any((page) => wanted.contains(page.slug.split('/')[0])),
    );
    if (chosen.isEmpty) {
      err.writeln(
        'No group is called ${words.join(' ')}. '
        'The groups: ${groups.keys.join('; ')}.',
      );
      return _notFound;
    }
    for (final MapEntry(key: group, value: all) in chosen) {
      out.writeln(group);
      for (final page in all) {
        out.writeln('  ${page.slug} - ${page.title}. ${page.description}');
      }
    }
    return _found;
  }

  int _show(String word, {required bool isWhole}) {
    final [slug, ...anchors] = word.split('#');
    final page =
        pages.find(slug) ??
        pages.about(slug) ??
        pages.standingFor(slug).firstOrNull;
    if (page == null) {
      if (api.find(slug.split('.').first) != null) return _describe(word);
      err.writeln('There is no page $slug.');
      final near = search(slug, _sectionEntries).map((one) => one.$1.$1.slug);
      if (near.isNotEmpty) {
        err.writeln('Pages near it: ${near.toSet().take(5).join(', ')}.');
      }
      return _notFound;
    }
    if (anchors case [final anchor, ...] when anchor.isNotEmpty) {
      final section = page.sectionText(anchor);
      if (section != null) {
        out.writeln(section);
        return _found;
      }
      err.writeln('${page.slug} has no section $anchor. Its contents:\n');
      _contents(page, err);
      return _notFound;
    }
    if (isWhole || page.text.length <= _wholePage) {
      out.writeln(page.text);
    } else {
      out.writeln('${page.sections.first.text}\n');
      _contents(page, out);
    }
    if (page.names.isNotEmpty) {
      out.writeln('\nNames for `api`: ${page.names.join(', ')}');
    }
    return _found;
  }

  void _contents(DocPage page, StringSink into) {
    into.writeln('The sections of ${page.slug}, for `show ${page.slug}#...`:');
    for (final section in page.sections.skip(1)) {
      final size = (section.text.length / 1000).toStringAsFixed(1);
      final indent = '  ' * (section.level - 1);
      into.writeln('$indent#${section.anchor} ($size KB)');
    }
  }

  int _describe(String word, {bool isShort = false}) {
    final [name, ...members] = word.split('.');
    final found = api.find(name);
    if (found == null) {
      _complain(name);
      return _notFound;
    }
    if (members.isNotEmpty) return _describeMember(found, members.join('.'));
    final head = found.declaration.head;
    out.writeln("import '${found.import}';");
    final page = pages.about(name);
    if (page != null) out.writeln('Page: ${page.slug}');
    final outline = outlineOf(found, api);
    if (isShort) {
      out.writeln('\n```dart\n${withoutDocs(outline)}\n```');
    } else {
      out
        ..writeln('Source: ${found.file.path}:${found.declaration.line}\n')
        ..writeln(guidanceOf(found.declaration))
        ..writeln('\n```dart\n$outline\n```');
    }
    if (RegExp(r'\b(?:sealed|abstract|interface)\b').hasMatch(head)) {
      final kinds = api.subtypesOf(name);
      if (kinds.isNotEmpty) out.writeln('\nIts kinds: ${kinds.join(', ')}');
    }
    return _found;
  }

  int _describeMember(PublicName type, String name) {
    final members = api
        .membersOf(type)
        .where((member) => member.name == name)
        .toList();
    if (members.isEmpty) {
      final own = {
        for (final member in api.membersOf(type))
          if (member.name != 'new') member.name,
      };
      err.writeln(
        '${type.name} has no $name of its own. It has: ${own.join(', ')}.',
      );
      return _notFound;
    }
    for (final member in members) {
      out
        ..writeln('```dart\n${memberOutline(member, type, api)}\n```')
        ..writeln(guidanceOf(member));
    }
    return _found;
  }

  void _complain(String name) {
    final elsewhere = pages.about(name);
    if (elsewhere != null) {
      err.writeln(
        '$name is on the page ${elsewhere.slug}, but its package is not among '
        "this app's dependencies.",
      );
      return;
    }
    err.writeln('No library of these packages has the name $name.');
    final standing = pages.standingFor(name);
    if (standing.isEmpty) {
      final near = nearest(name, api.names).take(5);
      err.writeln('Names near it: ${near.join(', ')}.');
    }
    for (final page in standing) {
      err.writeln('What does its work here: ${page.slug} - ${page.title}.');
    }
  }

  late final List<SearchEntry<(DocPage, DocSection)>> _sectionEntries = [
    for (final page in pages.all)
      for (final section in page.sections)
        SearchEntry(
          (page, section),
          [
            (page.title, 4),
            (page.slug, 2),
            (page.words.join(' '), 4),
            (section.title, 5),
            if (section.level == 1) (page.description, 3),
            (section.text, 1),
          ],
        ),
  ];

  late final List<SearchEntry<PublicName>> _nameEntries = [
    for (final name in api.all)
      SearchEntry(name, [(name.name, 4), (name.declaration.summary, 1)]),
  ];

  int _search(String query) {
    final sections = [
      for (final (target, score) in search(query, _sectionEntries))
        (target, score * _standingOf(target.$1, target.$2)),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final names = search(query, _nameEntries);
    if (sections.isEmpty && names.isEmpty) {
      err.writeln('Nothing here says anything about: $query.');
      return _notFound;
    }
    final byPage = <DocPage, List<DocSection>>{};
    for (final ((page, section), _) in sections) {
      if (byPage.length == _shownPages && !byPage.containsKey(page)) continue;
      final own = byPage.putIfAbsent(page, () => []);
      if (own.length < _shownSections) own.add(section);
    }
    for (final MapEntry(key: page, value: own) in byPage.entries) {
      out.writeln('${page.slug} - ${page.description}');
      for (final section in own) {
        if (section.anchor.isEmpty) continue;
        out.writeln('  ${page.slug}#${section.anchor}');
      }
    }
    if (names.isNotEmpty) {
      out.writeln('\nNames:');
      for (final (name, _) in names.take(_shownNames)) {
        final summary = firstSentenceOf(name.declaration.doc);
        out.writeln('  ${name.name} - $summary');
      }
    }
    return _found;
  }
}

/// How near a section stands to the task of an app's developer, from 0 to 1:
/// how the glass works inside and what the showcases do come after the
/// components, and a page's tests and tables after its prose.
double _standingOf(DocPage page, DocSection section) {
  final part = switch (page.slug.split('/').first) {
    'inside' => 0.6,
    'gallery' => 0.7,
    'motion' => 0.8,
    _ => 1.0,
  };
  const aside = {'test-it', 'reference', 'everything-on-this-page'};
  return aside.contains(section.anchor) ? part * 0.7 : part;
}

/// The command over the package in [home], beside the [neighbours] an app
/// has too.
DocsCommand docsCommandOf(
  Directory home, {
  required StringSink out,
  required StringSink err,
  Map<String, Directory> neighbours = const {},
}) => DocsCommand(
  pages: DocPages(Directory.fromUri(home.uri.resolve('doc/'))),
  api: PublicApi({'apple_liquid_glass': home, ...neighbours}),
  out: out,
  err: err,
);
