import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0,
  before: (tester) => tester.tap(find.text('Close')),
  steps: [
    Drag(
      0.5,
      2.6,
      find.text('Save'),
      to: find.text('Keep drawing'),
      lift: 0.4,
    ),
    Tap(3.5, find.text('Close')),
  ],
);
