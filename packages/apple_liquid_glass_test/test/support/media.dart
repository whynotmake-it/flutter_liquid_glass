import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _reader = Key('media reader');

/// Pumps a bare tree under the test's view, as an app's root reads it, and
/// returns the [MediaQueryData] it reads now: each call reads afresh.
Future<MediaQueryData> mediaOf(WidgetTester tester) async {
  await tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: const SizedBox(key: _reader),
    ),
  );
  return MediaQuery.of(tester.element(find.byKey(_reader)));
}
