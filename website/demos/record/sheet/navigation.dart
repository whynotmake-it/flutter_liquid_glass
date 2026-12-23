import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  before: (tester) => tester.tap(find.text('Add a stop')),
  steps: [
    Tap(0.6, find.text('Camps')),
    Tap(2.8, find.backButton()),
  ],
);
