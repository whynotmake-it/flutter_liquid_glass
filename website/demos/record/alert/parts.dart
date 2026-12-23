import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 1.5,
  steps: [
    Tap(0.5, find.text('Egg timer')),
    Tap(2.4, find.text('Stop')),
  ],
);
