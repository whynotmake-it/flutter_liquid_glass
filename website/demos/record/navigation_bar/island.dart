import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.1,
  steps: [
    Tap(0.8, find.text('Pasta')),
    Tap(2.6, find.text('8:40')),
  ],
);
