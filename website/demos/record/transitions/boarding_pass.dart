import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 1.4,
  steps: [
    Tap(0.5, find.text('Lisbon')),
    Tap(2.4, find.text('Lisbon')),
  ],
);
