import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 1.5,
  fade: 0.5,
  steps: [
    Tap(0.5, find.text('Accessibility')),
    Tap(1.8, find.text('Menus')),
    Tap(3.1, find.text('Shuffle')),
  ],
);
