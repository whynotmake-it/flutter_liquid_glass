import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.2,
  steps: [
    Tap(0.5, find.text('Allegro')),
    Tap(2.8, find.text('Adagio')),
  ],
);
