import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  steps: [
    Drag(
      0.5,
      1.4,
      find.byType(PageView),
      by: const Offset(260, 0),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      2.2,
      2.6,
      find.byType(PageView),
      by: const Offset(-280, 0),
      lift: 0.05,
      curve: Curves.easeIn,
    ),
    Drag(
      3.6,
      4,
      find.byType(PageView),
      by: const Offset(280, 0),
      lift: 0.05,
      curve: Curves.easeIn,
    ),
  ],
);
