import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/live/lens.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 1.3,
  steps: [
    Drag(
      0.4,
      2.2,
      find.byType(RangePicker),
      at: const Alignment(-0.74, 0),
      by: const Offset(330 * 1.4, 0),
      lift: 0.3,
    ),
    Drag(
      2.9,
      4.5,
      find.byType(RangePicker),
      at: const Alignment(0.74, 0),
      by: const Offset(-330 * 1.4, 0),
      lift: 0.3,
    ),
  ],
);
