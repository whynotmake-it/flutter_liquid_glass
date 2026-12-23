import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 1.62,
  steps: [
    Tap(0.5, find.text('Passport')),
    Tap(1.45, find.text('Rain jacket')),
    Tap(2.8, find.text('Passport')),
    Tap(3, find.text('Rain jacket')),
  ],
);
