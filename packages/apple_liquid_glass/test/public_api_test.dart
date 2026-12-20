import 'dart:io';

import 'package:api_listing/api_listing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ApiListing listing;

  setUpAll(() async {
    listing = await listApi(Directory.current);
  });

  void hold(String? failure) {
    if (failure != null) fail(failure);
  }

  test('the public API matches test/api/public_api.txt', () {
    hold(
      checkSnapshot(
        File('test/api/public_api.txt'),
        listing.api,
        update: updateRequested,
      ),
    );
  });

  test('the public names match test/api/public_names.txt', () {
    hold(
      checkSnapshot(
        File('test/api/public_names.txt'),
        listing.names,
        update: updateRequested,
      ),
    );
  });

  test('no public parameter has a private name', () {
    expect(listing.privateParameters, isEmpty);
  });

  test('every public class that extends Motion is named *Motion', () {
    const motionVocabulary = {'MotionScroll', 'Presence', 'PresentedProgress'};
    final header = RegExp(
      r'^(?:\w+ )*class (\w+)(?:<.*>)? extends (\w+)',
      multiLine: true,
    );
    final superclassOf = {
      for (final match in header.allMatches(listing.api))
        match.group(1)!: match.group(2)!,
    };
    bool extendsMotion(String name) {
      for (var at = superclassOf[name]; at != null; at = superclassOf[at]) {
        if (at == 'Motion') return true;
      }
      return false;
    }

    final laws = superclassOf.keys.where(extendsMotion).toSet();
    expect(laws, containsAll(motionVocabulary));
    expect(
      laws.where(
        (name) => !name.endsWith('Motion') && !motionVocabulary.contains(name),
      ),
      isEmpty,
    );
  });

  test('public signatures leak only the internal types listed', () {
    hold(
      checkAllowlist(
        File('test/api/internal_in_signatures.txt'),
        listing.leaks,
        update: updateRequested,
      ),
    );
  });
}
