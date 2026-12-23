import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  steps: [
    Tap(0.5, find.text('Seedlings')),
    Tap(1.8, find.text('Night')),
    Tap(3.1, find.text('Day')),
  ],
);
