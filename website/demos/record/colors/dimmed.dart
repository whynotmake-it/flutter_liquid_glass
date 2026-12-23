import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.8,
  steps: [
    Tap(0.7, find.text('Clear')),
    Tap(2.6, find.text('Keep')),
  ],
);
