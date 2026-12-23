import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.7,
  steps: [
    Press(0.5, 1.4, find.text('Rua Augusta')),
    Tap(2.4, find.text('Star')),
    Press(3.6, 4.4, find.text('Rua Augusta')),
    Tap(4.7, find.text('Remove star')),
  ],
);
