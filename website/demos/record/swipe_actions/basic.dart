import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.8,
  still: 1.8,
  steps: [
    Drag(0.5, 1.1, find.text('Tomas'), by: const Offset(-170, 0)),
    Tap(2.4, find.text('Bike workshop')),
    Drag(3.3, 3.9, find.text('Tomas'), by: const Offset(260, 0)),
    Drag(4.7, 5.2, find.text('Tomas'), by: const Offset(260, 0)),
  ],
);
