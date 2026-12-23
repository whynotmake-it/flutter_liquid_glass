import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.62,
  steps: [
    Press(0.4, 1.4, find.text('Boston fern'), at: const Alignment(2.4, 0)),
    Press(2.6, 3.5, find.text('Boston fern'), at: const Alignment(2.4, 0)),
  ],
);
