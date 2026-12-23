import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0.86,
  steps: [
    Tap(0.5, find.text('This week')),
    Tap(2.5, find.text('Last week')),
  ],
);
