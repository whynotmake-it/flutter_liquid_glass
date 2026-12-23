import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 0.72,
  fade: 0.5,
  steps: [
    Tap(0.5, find.text('Neon Rain')),
    Tap(1.5, find.text('Ranunculus')),
    Tap(1.75, find.text('Long Shadow')),
    Tap(3, find.text('Shuffle')),
    Tap(4, find.text('Shuffle')),
  ],
);
