import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 1.4,
  steps: [
    Tap(0.5, find.text('Jars')),
    Tap(2.8, find.text('Dry')),
  ],
);
