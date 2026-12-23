import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 1.9,
  steps: [
    Tap(0.4, find.text('Archive the letter')),
    Tap(3, find.text('Undo')),
  ],
);
