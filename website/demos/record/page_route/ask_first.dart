import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.8,
  still: 1.9,
  before: (tester) async {
    await tester.tap(find.text('Fig jam'));
  },
  steps: [
    Tap(0.6, find.backButton()),
    Tap(2.4, find.text('Keep Editing')),
  ],
);
