import 'dart:io';

import 'package:api_listing/api_listing.dart';
import 'package:flutter_test/flutter_test.dart';

/// The names this package exports from `apple_liquid_glass` itself.
const _reexported = {
  'ManualMotionClock',
  'MotionHapticCall',
  'MotionHapticEvent',
  'MotionHapticRecorder',
};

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

  test('public signatures leak only the internal types listed', () {
    hold(
      checkAllowlist(
        File('test/api/internal_in_signatures.txt'),
        listing.leaks,
        update: updateRequested,
      ),
    );
  });

  test('no name of its own is also a name of apple_liquid_glass, which a '
      'test imports beside it', () {
    final apple = File(
      '../apple_liquid_glass/test/api/public_names.txt',
    ).readAsLinesSync().toSet();
    final own = listing.names
        .split('\n')
        .where((name) => name.isNotEmpty && !_reexported.contains(name));
    expect(own.where(apple.contains), isEmpty);
  });
}
