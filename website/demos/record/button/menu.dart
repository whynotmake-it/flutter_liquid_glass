import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 1.7,
  steps: [
    Tap(0.5, find.text('Sort trips')),
    Tap(2.3, find.text('Date')),
  ],
);
