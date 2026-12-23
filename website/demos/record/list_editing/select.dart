import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.8,
  still: 3.2,
  steps: [
    Tap(0.5, find.text('Select')),
    Tap(1.4, find.text('Blackbird')),
    Tap(2, find.text('Night market')),
    Tap(2.6, find.text('Church bells')),
    Tap(4.4, find.text('Done')),
  ],
);
