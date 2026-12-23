import 'package:glass_docs_demos/demos/live/timer.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 1.8,
  steps: [
    Tap(0.5, find.byType(KitchenTimer)),
    Tap(2.4, find.byType(KitchenTimer)),
  ],
);
