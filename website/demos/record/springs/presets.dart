import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.2,
  still: 5.9,
  steps: [
    Tap(0.5, find.text('smooth')),
    Tap(2, find.text('snappy')),
    Tap(3.5, find.text('interactive')),
    Tap(4.7, find.text('bouncy')),
  ],
);
