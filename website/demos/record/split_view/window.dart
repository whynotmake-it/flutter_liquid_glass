import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _corner = find.byKey(const ValueKey('corner'));

final script = Script(
  seconds: 6,
  still: 2.7,
  steps: [
    Drag(0.6, 2.4, _corner, by: const Offset(-440, 0)),
    Drag(3.3, 5.1, _corner, by: const Offset(440, 0)),
  ],
);
