import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 0,
  steps: [
    Tap(0.6, find.text('Hide counts')),
    Tap(2.5, find.text('Hide counts')),
  ],
);
