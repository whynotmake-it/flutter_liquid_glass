import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.5,
  steps: [
    Tap(0.6, find.text('Kitchen')),
    Tap(1.4, find.text('Porch')),
    Tap(2.6, find.text('Kitchen')),
    Tap(3.3, find.text('Porch')),
  ],
);
