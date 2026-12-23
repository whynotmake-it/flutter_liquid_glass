import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  before: (tester) async {
    await tester.tap(find.byIcon(CupertinoIcons.map));
    await tester.pump();
  },
  steps: [
    Drag(
      0.6,
      1.7,
      find.text('Cliff path'),
      by: const Offset(0, -330),
      lift: 0.1,
    ),
    Drag(
      2.6,
      3.6,
      find.text('Cliff path'),
      by: const Offset(0, 330),
      lift: 0.1,
    ),
  ],
);
