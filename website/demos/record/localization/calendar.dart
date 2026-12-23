import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.4,
  steps: [
    Tap(0.6, find.text('Nederlands')),
    Tap(1.9, find.text('22')),
    Tap(2.9, find.text('14')),
    Tap(3.7, find.text('English')),
  ],
);
