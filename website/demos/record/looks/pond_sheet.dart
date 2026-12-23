import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 0.3,
  before: (tester) async {
    await tester.tap(find.text('Who lives here'));
  },
  steps: [
    Drag(
      0.5,
      2.3,
      find.text('In the water'),
      by: const Offset(0, -330),
      lift: 0.1,
    ),
    Drag(
      3,
      4,
      find.text('In the water'),
      by: const Offset(0, 330),
      lift: 0.1,
    ),
  ],
);
