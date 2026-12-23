import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.9,
  fade: 0.4,
  steps: [
    Do(0.5, (tester) => _scroll(tester, to: 420)),
    Do(3.6, (tester) => _scroll(tester, to: 0)),
  ],
);

void _scroll(WidgetTester tester, {required double to}) {
  for (final list in tester.stateList<ScrollableState>(
    find.byType(Scrollable),
  )) {
    list.position
        .animateTo(
          to,
          duration: Duration(milliseconds: to == 0 ? 1600 : 3000),
          curve: Curves.easeInOut,
        )
        .ignore();
  }
}
