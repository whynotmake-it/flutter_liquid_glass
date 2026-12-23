import 'dart:convert';
import 'dart:io';

import 'package:docs_api/src/api.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

typedef Json = Map<String, Object?>;

void main() {
  late Directory temp;
  late ApiDocs docs;
  late Json api;
  late Json symbols;

  Json symbol(String id) => symbols[id]! as Json;

  List<Json> list(Json from, String key) =>
      (from[key]! as List<Object?>).cast<Json>();

  Json entry(String id, String key, String name) => list(
    symbol(id),
    key,
  ).firstWhere((entry) => entry['name'] == name);

  Json param(Json from, String name) =>
      list(from, 'params').firstWhere((param) => param['name'] == name);

  setUpAll(() async {
    temp = copyFixtures();
    docs = await readApi(temp, from: 'high', documented: ['low', 'high']);
    api = jsonDecode(jsonEncode(docs.json)) as Json;
    symbols = api['symbols']! as Json;
  });

  tearDownAll(() => temp.deleteSync(recursive: true));

  test('names a symbol by the package that declares it', () {
    expect(symbols.keys, [
      'high/Gauge',
      'high/GaugeBuilder',
      'high/Gauged',
      'high/StyledGauge',
      'high/Unit',
      'low/Shape',
      'low/Square',
    ]);
    final [low, high] = list(api, 'packages');
    expect(low['version'], '1.2.3');
    expect(low['description'], 'The lower package of two.');
    final [umbrella, widgets] = list(high, 'libraries');
    expect(umbrella['exports'], contains('low/Shape'));
    expect(widgets['name'], 'widgets');
    expect(
      list(low, 'libraries').single['doc'],
      'The shapes.\n\nStart with [`Shape`](api:low/Shape).',
    );
  });

  test('finds the most specific library of a symbol', () {
    expect(symbol('high/Gauge')['home'], 'package:high/widgets.dart');
    expect(symbol('high/Gauge')['libraries'], [
      'package:high/high.dart',
      'package:high/widgets.dart',
    ]);
    expect(symbol('low/Shape')['home'], 'package:low/low.dart');
  });

  test('links comment references and expands templates', () {
    expect(
      symbol('low/Shape')['doc'],
      'A closed shape, drawn on an '
      '[`Iterable`](https://api.flutter.dev/flutter/dart-core/'
      'Iterable-class.html).\n'
      '\n'
      'It has [`sides`](api:low/Shape#sides) sides.\n'
      '\n'
      '```dart\n'
      'final list = [Shape];\n'
      '```',
    );
    expect(
      symbol('low/Square')['doc'],
      'A square of [`size`](api:low/Square#size).\n'
      '\n'
      'It has [`sides`](api:low/Shape#sides) sides.',
    );
    expect(
      symbol('high/Gauge')['doc'],
      'Shows a value in [`unit`](api:high/Gauge#unit); see '
      '[`Gauge.count`](api:high/Gauge#new.count), `new Gauge` and `Missing`.\n'
      '\n'
      'The [`shape`](api:high/Gauge#shape): any [`Shape`](api:low/Shape).',
    );
  });

  test('reports the references that link nowhere', () {
    expect(docs.problems, [
      'high/lib/src/widgets/gauge.dart:22: [_hidden] is not public',
      'high/lib/src/widgets/gauge.dart:28: [Missing] resolves to nothing',
      'high/lib/src/widgets/gauge.dart:28: [new Gauge] is no reference',
    ]);
  });

  test('gives a primary constructor its docs, parameters and fields', () {
    final constructor = entry('low/Square', 'constructors', 'new');
    expect(constructor['doc'], 'Creates a square.');
    expect(constructor['const'], isTrue);
    expect(param(constructor, 'size'), {
      'name': 'size',
      'type': [
        {
          'text': 'int',
          'url': 'https://api.flutter.dev/flutter/dart-core/int-class.html',
        },
      ],
      'required': true,
      'named': true,
      'doc': 'The length of a side.',
      'from': 'low/Square#size',
    });
    final scale = param(constructor, 'scale');
    expect(scale['default'], '1');
    expect(scale['doc'], 'How much it is scaled.');
    expect(scale['from'], 'low/Shape#scale');
    expect(
      entry('low/Square', 'members', 'size')['doc'],
      'The length of a side.',
    );
  });

  test('follows a redirecting factory to the parameters it stands for', () {
    final constructor = entry('low/Shape', 'constructors', 'square');
    expect(param(constructor, 'scale')['default'], '1');
    expect(param(constructor, 'size')['doc'], 'The length of a side.');
  });

  test('leaves out a constructor no app can call', () {
    expect(
      list(symbol('low/Shape'), 'constructors').map((entry) => entry['name']),
      ['square'],
    );
  });

  test('tells a constructor from a member of its name', () {
    expect(
      entry('low/Shape', 'constructors', 'square')['id'],
      'low/Shape#square',
    );
    final gauge = symbol('high/Gauge');
    expect(list(gauge, 'constructors').map((entry) => entry['id']), [
      'high/Gauge#new',
      'high/Gauge#new.count',
    ]);
    expect(entry('high/Gauge', 'members', 'count')['id'], 'high/Gauge#count');
  });

  test('takes the docs of what a member overrides', () {
    final unit = entry('high/Gauge', 'members', 'unit');
    expect(unit['docInherited'], isTrue);
    expect(unit['overrides'], 'high/Gauged#unit');
    expect(unit['summary'], startsWith('What it is measured in, a [`Unit`]'));
    final equals = entry('high/Gauge', 'members', 'operator ==');
    expect(
      equals['overrides'],
      'https://api.flutter.dev/flutter/dart-core/Object/operator_equals.html',
    );
    expect(equals['kind'], 'operator');
  });

  test('describes a parameter by a field of its name or by a mention', () {
    final constructor = entry('high/Gauge', 'constructors', 'new');
    expect(param(constructor, 'level')['doc'], 'Its level, from 0.');
    final move = entry('high/Gauge', 'members', 'move');
    expect(param(move, 'value')['mention'], 'Moves to `value` at once.');
    expect(param(move, 'jump')['mention'], 'The `jump` skips the way:');
    expect(param(move, 'long')['mention'], 'a `long` way only.');
  });

  test('gives a default the value of the private constant it names', () {
    final turn = entry('high/Gauge', 'members', 'turn');
    expect(param(turn, 'angle')['default'], '2');
    expect(param(turn, 'unit')['default'], 'Unit.foot');
    expect(param(turn, 'shape')['default'], 'const Gauge()');
    expect(param(turn, 'turned'), isNot(contains('default')));
    expect(textOf(turn['signature']), isNot(contains('_')));
  });

  test('shows a getter and its setter once', () {
    final level = entry('high/Gauge', 'members', 'level');
    expect(level['kind'], 'getter');
    expect(textOf(level['signature']), 'int get level');
    expect(textOf(level['setter']), 'set level(int value)');
  });

  test('gives a class the members of its private mixin', () {
    final gauge = symbol('high/StyledGauge');
    expect(gauge['deprecated'], 'Use Gauge.');
    expect(gauge.containsKey('mixins'), isFalse);
    final copyWith = entry('high/StyledGauge', 'members', 'copyWith');
    expect(copyWith['id'], 'high/StyledGauge#copyWith');
    expect(param(copyWith, 'shape')['from'], 'high/Gauge#shape');
    final [inherited] = list(gauge, 'inherited');
    expect(inherited['from'], 'high/Gauge');
    expect(
      list(inherited, 'members').map((member) => member['name']),
      [
        'shape',
        'unit',
        'level',
        'count',
        'operator ==',
        'hashCode',
        'move',
        'turn',
      ],
    );
  });

  test('lists subtypes, superclasses and enum values', () {
    expect(symbol('low/Shape')['subtypes'], ['low/Square']);
    expect(symbol('high/Gauged')['subtypes'], ['high/Gauge']);
    expect(
      (symbol('high/StyledGauge')['superclasses']! as List).map(textOf),
      ['Gauge'],
    );
    expect(
      list(symbol('high/Unit'), 'values').map((value) => value['value']),
      ["(1, 'm')", "(0.3048, 'ft')"],
    );
  });

  test('writes declarations as they read', () {
    expect(
      textOf(symbol('low/Square')['signature']),
      'final class Square extends Shape',
    );
    expect(
      textOf(symbol('high/GaugeBuilder')['signature']),
      'typedef GaugeBuilder<T extends Object> = '
      'Gauge Function(T value, Unit? unit)',
    );
    expect(
      textOf(entry('high/Gauge', 'constructors', 'new')['signature']),
      'const Gauge({Shape? shape, Unit unit = Unit.metre, int level = 0})',
    );
    expect(
      textOf(entry('high/Gauge', 'members', 'largest')['signature']),
      'static const int largest = 100',
    );
    expect(
      textOf(entry('high/Gauge', 'members', 'scale')['signature']),
      'static const int scale',
      reason: 'a private name says nothing to a reader',
    );
    expect(
      entry('high/Gauge', 'members', 'scale'),
      isNot(contains('value')),
    );
  });
}
