import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 1.8,
  steps: [
    Tap(0.5, find.text('Lights out')),
    Tap(2.6, find.text('Not yet')),
  ],
);
