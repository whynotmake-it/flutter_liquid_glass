import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 3,
  steps: [
    Tap(0.5, find.text('Select')),
    Tap(1.6, find.text('Mira laughs')),
    Tap(2.3, find.text('The old fridge')),
    Tap(3.7, find.text('Done')),
  ],
);
