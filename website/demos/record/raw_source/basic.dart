import 'package:glass_docs_demos/demos/raw_source/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.6,
  steps: [
    Tap(0.5, find.byType(Compass)),
    Tap(2.6, find.text('Explore')),
  ],
);
