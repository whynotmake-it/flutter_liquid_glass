import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 1.8,
  fade: 0.4,
  steps: [
    Tap(0.8, find.text('Cami de Cavalls')),
    Tap(3.2, find.text('Plain of Six Glaciers')),
  ],
);
