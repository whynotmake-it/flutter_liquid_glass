import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/api_listing.dart';

void main() {
  final classes = {
    for (final declaration in readApiListing(
      File('test/api/public_api.txt').readAsStringSync(),
    ))
      if (declaration.kind == 'class' && !declaration.byReference)
        declaration.name!: declaration,
  };

  Set<String> overridesOf(ListedDeclaration declaration) => {
    for (final member in declaration.members)
      if (member.first.startsWith('  overrides:'))
        for (final name
            in member.join(' ').substring('  overrides:'.length).split(','))
          name.trim(),
  };

  bool describesItself(ListedDeclaration? declaration) {
    if (declaration == null) return false;
    final overrides = overridesOf(declaration);
    return declaration.header.contains('Diagnosticable') ||
        overrides.contains('toString') ||
        overrides.contains('debugFillProperties') ||
        describesItself(classes[declaration.superclass]);
  }

  test('every public class with value equality says what it holds', () {
    expect(
      [
        for (final declaration in classes.values)
          if (overridesOf(declaration).contains('==') &&
              !describesItself(declaration))
            declaration.name,
      ],
      isEmpty,
      reason:
          'A public class that overrides == also overrides toString or '
          'mixes in Diagnosticable, so a failed expect shows what differs.',
    );
  });

  test('every raw core widget fills its diagnostics', () {
    expect([
      for (final declaration in classes.values)
        if (declaration.name!.startsWith('RawGlass') &&
            (declaration.superclass?.endsWith('Widget') ?? false) &&
            !overridesOf(declaration).contains('debugFillProperties'))
          declaration.name,
    ], isEmpty);
  });
}
