import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 3,
  steps: [
    Tap(0.6, find.text('Apart')),
    Tap(1.9, find.text('Ends')),
    Tap(3.2, find.text('Even')),
    Tap(4.5, find.text('Together')),
  ],
);
