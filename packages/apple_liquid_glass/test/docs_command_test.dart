import 'dart:io';

import 'package:apple_liquid_glass/src/docs/api.dart';
import 'package:apple_liquid_glass/src/docs/command.dart';
import 'package:apple_liquid_glass/src/docs/dart_source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const _packages = [
  'apple_liquid_glass',
  'liquid_glass_renderer',
  'apple_liquid_glass_test',
];

void main() {
  final out = StringBuffer();
  final err = StringBuffer();
  final command = docsCommandOf(
    Directory.current,
    out: out,
    err: err,
    neighbours: {
      for (final name in _packages.skip(1))
        name: Directory.fromUri(Directory.current.uri.resolve('../$name/')),
    },
  );
  final PublicApi(:find, :membersOf) = command.api;

  setUp(() {
    out.clear();
    err.clear();
  });

  File listingOf(String package, String file) =>
      File.fromUri(Directory.current.uri.resolve('../$package/test/api/$file'));

  test('it knows every public name of the three packages', () {
    final names = {
      for (final package in _packages)
        ...listingOf(package, 'public_names.txt').readAsLinesSync(),
    }..remove('');
    expect(names.where((name) => find(name) == null), isEmpty);
  });

  test('the skills ask it for pages, sections and names it has', () {
    final wrong = <String>[];
    for (final (skill, text) in _skills()) {
      for (final match in RegExp(
        r'dart run apple_liquid_glass:docs ([a-z][^`\n]*)',
      ).allMatches(text)) {
        final words = [
          for (final word in RegExp('"[^"]*"|[^" ]+').allMatches(
            match.group(1)!,
          ))
            word.group(0)!.replaceAll('"', ''),
        ];
        if (words.last.contains('<')) continue;
        if (command.run(words) != 0) wrong.add('$skill: ${words.join(' ')}');
      }
      final slugs = RegExp(
        '`(?:show )?((?:guide|widgets|glass|motion|testing|renderer|gallery)/[a-z_-]+(?:#[a-z_-]+)?)`',
      );
      for (final match in slugs.allMatches(text)) {
        final page = match.group(1)!;
        if (command.run(['show', page]) != 0) wrong.add('$skill: $page');
      }
    }
    expect(wrong, isEmpty);
  });

  test('the names the skills say exist', () {
    final name = RegExp(
      r'^(?:Glass|LiquidGlass|RawGlass|Motion|showGlass|precache)\w+',
    );
    final wrong = {
      for (final (skill, text) in _skills())
        if (!skill.endsWith('upgrade'))
          for (final code in RegExp('`([^`]+)`').allMatches(
            text.replaceAll(RegExp('```.*?```', dotAll: true), ''),
          ))
            if (name.stringMatch(code.group(1)!) case final word?
                when find(word) == null)
              '$skill: $word',
    };
    expect(wrong, isEmpty);
  });

  test('it reads the constructors and parameters the analyzer reads', () {
    final wrong = <String>[];
    for (final package in _packages) {
      final listing = listingOf(package, 'public_api.txt').readAsStringSync();
      for (final MapEntry(key: type, value: constructors) in _constructorsIn(
        listing,
      ).entries) {
        final found = find(type);
        if (found == null) continue;
        final read = {
          for (final member in membersOf(found))
            if (member.kind == DeclarationKind.constructor)
              member.name: {for (final one in member.parameters!) one.name},
        };
        for (final MapEntry(key: name, value: parameters)
            in constructors.entries) {
          final isForSubtypes = RegExp(
            'abstract|sealed',
          ).hasMatch(found.declaration.head);
          if (isForSubtypes && read[name] == null) continue;
          if (!setEquals(read[name], parameters)) {
            wrong.add('$type.$name: ${read[name]} for $parameters');
          }
        }
      }
    }
    expect(wrong, isEmpty);
  });

  test('every page names what the packages have', () {
    expect(command.pages.all, hasLength(greaterThan(100)));
    expect([
      for (final page in command.pages.all)
        for (final name in page.names)
          if (find(name) == null) '${page.slug}: $name',
    ], isEmpty);
  });

  test('every link between the pages leads somewhere', () {
    final link = RegExp(r'\]\(([\w/-]+)(?:#([^)\s]+))?\)');
    expect([
      for (final page in command.pages.all)
        for (final match in link.allMatches(page.text))
          if (switch (command.pages.find(match.group(1)!)) {
            null => true,
            final target =>
              match.group(2) != null &&
                  target.sectionText(match.group(2)!) == null,
          })
            '${page.slug}: ${match.group(0)}',
    ], isEmpty);
  });

  for (final MapEntry(key: question, value: page) in const {
    'delete a row by swipe': 'widgets/swipe-actions',
    'go_router tabs': 'guide/existing-app',
    'pull to refresh': 'widgets/refresh',
    'confirm destructive action': 'widgets/alert',
    'search in tab bar': 'widgets/tab-bar',
    'composer above the keyboard': 'widgets/safe-area-bar',
    'dark mode': 'guide/theme',
    'larger text': 'guide/accessibility',
    'pumpAndSettle': 'testing/overview',
    'first frame shaders': 'guide/install',
    'BottomNavigationBar': 'widgets/tab-bar',
    'undo': 'widgets/toast',
    'tint a shape': 'renderer/color',
  }.entries) {
    test('a search for "$question" leads to $page', () {
      expect(command.run(['search', question]), 0);
      final pages = RegExp(
        '^([a-z]+/[a-z0-9-]+) - ',
        multiLine: true,
      ).allMatches('$out').map((match) => match.group(1));
      expect(pages.take(3), contains(page));
    });
  }

  test('a short page shows whole, a long one its contents', () {
    expect(command.run(['show', 'switch']), 0);
    expect('$out', contains('## Put it in a list'));
    out.clear();
    expect(command.run(['show', 'widgets/raw']), 0);
    expect('$out', contains('#a-night-bus ('));
    expect('$out'.length, lessThan(12000));
    final contents = '$out'.length;
    out.clear();
    expect(command.run(['show', 'widgets/raw', '--all']), 0);
    expect('$out'.length, greaterThan(contents * 4));
  });

  test('a section shows with the ones below it', () {
    expect(command.run(['show', 'raw#three-complete-designs']), 0);
    expect('$out', startsWith('## Three complete designs'));
    expect('$out', contains('### A tape deck'));
    expect('$out', isNot(contains('## Every core')));
  });

  test('a class shows its parameters with their types and docs', () {
    expect(command.run(['api', 'GlassListAccessory']), 0);
    expect(
      '$out',
      allOf(
        contains("import 'package:apple_liquid_glass/apple_liquid_glass.dart'"),
        contains('Page: widgets/list'),
        contains('const GlassListAccessory.detail({'),
        contains('    VoidCallback? onPressed,'),
        isNot(contains('passport')),
      ),
    );
  });

  test('a short answer has the signatures without their docs', () {
    expect(command.run(['api', '--short', 'GlassSlider', 'GlassSwitch']), 0);
    expect(
      '$out',
      allOf(
        contains("import 'package:apple_liquid_glass/apple_liquid_glass.dart'"),
        contains('required ValueChanged<double>? onChanged,'),
        contains('class GlassSwitch extends'),
        isNot(contains('///')),
        isNot(contains('UISlider')),
      ),
    );
  });

  test('a member shows by itself', () {
    expect(command.run(['api', 'GlassListAccessory.delete']), 0);
    expect('$out', contains('required VoidCallback onPressed'));
    expect('$out', isNot(contains('GlassListAccessory.insert(')));
  });

  test("a name of Flutter's leads to the page that takes its place", () {
    expect(command.run(['api', 'CupertinoSwitch']), 1);
    expect('$err', contains('widgets/switch'));
    expect('$out', isEmpty);
  });

  test('a name that is not there leads to the ones near it', () {
    expect(command.run(['api', 'GlassNavBar']), 1);
    expect('$err', contains('GlassNavigationBar'));
    err.clear();
    expect(command.run(['api', 'GlassSwitch.color']), 1);
    expect('$err', contains('styleFrom'));
  });

  test('a page, a name and a question need no command', () {
    expect(command.run(['widgets/switch']), 0);
    expect('$out', startsWith('# Switch'));
    out.clear();
    expect(command.run(['GlassSwitch']), 0);
    expect('$out', contains('class GlassSwitch extends StatelessWidget'));
    expect(command.run(['BottomNavigationBar']), 1);
    expect('$err', contains('widgets/tab-bar'));
    out.clear();
    expect(command.run(['turn', 'a', 'setting', 'on']), 0);
    expect('$out', contains('widgets/switch'));
  });

  test('a command it does not understand gets the usage', () {
    expect(command.run(['show']), 64);
    expect(command.run(['list', '--json']), 64);
    expect('$err', contains('dart run apple_liquid_glass:docs <command>'));
    expect('$out', isEmpty);
    expect(command.run([]), 0);
    expect('$out', contains('dart run apple_liquid_glass:docs <command>'));
  });
}

/// The parameters of each constructor in [listing], a package's
/// `public_api.txt`, by type and constructor.
Map<String, Map<String, Set<String>>> _constructorsIn(String listing) {
  final types = <String, Map<String, Set<String>>>{};
  final header = RegExp(r'^(?:\w+ )*class (\w+)', multiLine: true);
  final starts = [...header.allMatches(listing)];
  for (final (index, start) in starts.indexed) {
    final isLast = index == starts.length - 1;
    final body = listing.substring(
      start.start,
      isLast ? null : starts[index + 1].start,
    );
    final type = start.group(1)!;
    final constructor = RegExp(
      '^  (?:const |factory )*$type(?:\\.(\\w+))?\\(',
      multiLine: true,
    );
    for (final match in constructor.allMatches(body)) {
      types.putIfAbsent(type, () => {})[match.group(1) ?? 'new'] = {
        for (final parameter in _splitArguments(body, match.end))
          _nameOf(parameter),
      };
    }
  }
  return types;
}

String _nameOf(String parameter) =>
    RegExp(r'(\w+)$').firstMatch(parameter.split(' = ').first)!.group(1)!;

/// The skills the packages ship: the name and the text of each.
Iterable<(String, String)> _skills() sync* {
  for (final package in _packages) {
    final folder = Directory.fromUri(
      Directory.current.uri.resolve('../$package/skills/'),
    );
    for (final skill in folder.listSync().whereType<Directory>()) {
      yield (
        skill.uri.pathSegments.reversed.skip(1).first,
        File.fromUri(skill.uri.resolve('SKILL.md')).readAsStringSync(),
      );
    }
  }
}

/// The arguments of the list that opens before [start].
List<String> _splitArguments(String text, int start) {
  final arguments = <String>[];
  var argument = '';
  var depth = 0;
  for (var at = start; at < text.length; at++) {
    final char = text[at];
    if (char == ')' && depth == 0) break;
    if ('(<'.contains(char)) depth++;
    if (')>'.contains(char)) depth--;
    if (depth == 0 && '{}[],'.contains(char)) {
      arguments.add(argument.trim());
      argument = '';
    } else {
      argument += char;
    }
  }
  return [
    ...arguments,
    argument.trim(),
  ].where((argument) => argument.isNotEmpty).toList();
}
