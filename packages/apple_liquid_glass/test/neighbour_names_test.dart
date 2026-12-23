import 'dart:io';

import 'package:api_listing/api_listing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/api_listing.dart';

const _umbrella = 'package:apple_liquid_glass/apple_liquid_glass.dart';

const _libraries = [
  'package:flutter/material.dart',
  'package:flutter/cupertino.dart',
  'package:flutter/widgets.dart',
  'package:flutter_test/flutter_test.dart',
  'package:material_ui/material_ui.dart',
  'package:cupertino_ui/cupertino_ui.dart',
  'package:motor/motor.dart',
  'package:heroine/heroine.dart',
  'package:stupid_simple_sheet/stupid_simple_sheet.dart',
  'package:bloc/bloc.dart',
  'package:flutter_bloc/flutter_bloc.dart',
  'package:provider/provider.dart',
  'package:flutter_riverpod/flutter_riverpod.dart',
  'package:go_router/go_router.dart',
  'package:flutter_animate/flutter_animate.dart',
];

const _flutter = '3.50.3';

const _regenerate =
    'UPDATE_API=1 flutter test --enable-impeller test/neighbour_names_test.dart';

const _pins = {
  'bloc': '9.2.3',
  'cupertino_ui': '1.1.8',
  'flutter_animate': '4.5.2',
  'flutter_bloc': '9.1.3',
  'flutter_riverpod': '3.5.0',
  'go_router': '18.2.1',
  'heroine': '0.7.2+2',
  'material_ui': '1.14.0',
  'motor': '1.1.0',
  'provider': '6.1.6',
  'stupid_simple_sheet': '0.9.1+1',
};

void main() {
  final snapshot = File('test/api/neighbour_names.txt');

  setUpAll(() async {
    if (!updateRequested) return;
    snapshot.writeAsStringSync(
      await listNeighbourNames(
        _libraries,
        packages: _pins,
        flutterRoot: flutterRootOf(Directory.current)!,
      ),
    );
  });

  test('test/api/neighbour_names.txt holds each library at its pin', () {
    final sections = readNameSections(snapshot.readAsStringSync());
    expect([for (final section in sections) section.library], _libraries);
    for (final section in sections) {
      final package = Uri.parse(section.library).pathSegments.first;
      expect(
        section.source,
        switch (_pins[package]) {
          final version? => '$package $version',
          null => 'Flutter $_flutter',
        },
        reason:
            'After a change of _libraries, _pins or _flutter, regenerate '
            'the snapshot (it needs the network):\n  $_regenerate',
      );
    }
  });

  test('the umbrella shares no name with a library an app imports beside '
      'it', () {
    final umbrella = _umbrellaNames();
    expect(umbrella, containsAll(['GlassButton', 'LiquidShape']));
    final shared = [
      for (final section in readNameSections(snapshot.readAsStringSync()))
        for (final name in section.names)
          if (umbrella.contains(name)) '$name (${section.library})',
    ];
    expect(
      shared,
      isEmpty,
      reason:
          'An app that imports $_umbrella beside one of these libraries '
          'gets ambiguous_import where it names one of these names: rename '
          'it, or leave it out of the umbrella.',
    );
  });
}

/// The names the umbrella exports: each declaration its section of
/// test/api/public_api.txt lists, in full or by reference, and each name it
/// re-exports from the renderer.
Set<String> _umbrellaNames() {
  final names = <String>{};
  for (final declaration in readApiListing(
    File('test/api/public_api.txt').readAsStringSync(),
  )) {
    if (declaration.library != _umbrella) continue;
    final header = declaration.header;
    if (header.startsWith('re-exported from')) {
      names.addAll(declaration.lines.map((line) => line.trim()));
    } else if (declaration.declares case final name?) {
      names.add(name);
    } else if (!header.startsWith('}') && !header.startsWith(')')) {
      fail('No name read from the line "$header" of $_umbrella.');
    }
  }
  return names;
}
