import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/live/materialize.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  steps: [
    Tap(0.6, find.byType(PhotoTools), at: const Alignment(0, 0.75)),
    Tap(2.2, find.byType(PhotoTools), at: const Alignment(0, 0.75)),
  ],
);
