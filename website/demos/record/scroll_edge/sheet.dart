import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 0,
  before: (tester) async {
    await tester.tap(find.text('Stops'));
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    Scrollable.of(
      tester.element(find.text('Old lighthouse')),
    ).position.jumpTo(70);
  },
);
