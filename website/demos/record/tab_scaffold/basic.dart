import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';
import 'package:glass_docs_demos/script.dart';

final _edge = find.byType(WindowEdge);

final script = Script(
  seconds: 7.5,
  still: 3.2,
  steps: [
    Drag(0.5, 2.4, _edge, by: const Offset(560, 0)),
    Drag(4.4, 6.2, _edge, by: const Offset(-560, 0)),
  ],
);
