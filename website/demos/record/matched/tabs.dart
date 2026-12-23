import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0.7,
  steps: [
    Tap(0.5, find.text('Winter')),
    Tap(1.6, find.text('Spring')),
    Tap(1.82, find.text('Autumn')),
    Tap(3.1, find.text('Summer')),
  ],
);
