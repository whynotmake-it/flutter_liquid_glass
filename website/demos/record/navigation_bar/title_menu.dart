import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 1.8,
  steps: [
    Tap(0.5, find.text('Lease 2027')),
    Tap(2.7, find.byType(ListView), at: const Alignment(0, 0.9)),
  ],
);
