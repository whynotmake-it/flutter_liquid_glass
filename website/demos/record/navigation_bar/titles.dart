import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 1.6,
  steps: [
    Tap(0.6, find.text('Large, with a line under it')),
    Tap(1.8, find.text('Large, in the row')),
    Tap(3, find.text('In the row')),
    Tap(4.2, find.text('With a line under it')),
    Tap(5.4, find.text('Large')),
  ],
);
