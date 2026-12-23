import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  steps: [
    Tap(0.6, find.text('24')),
    Tap(1.7, find.text('30')),
    Tap(2.8, find.text('8')),
    Tap(3.9, find.text('18')),
  ],
);
