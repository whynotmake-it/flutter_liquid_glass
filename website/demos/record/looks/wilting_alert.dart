import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 2.8,
  steps: [
    Tap(0.4, find.text('Start the holiday')),
    Tap(3.2, find.text('Ask Ida')),
  ],
);
