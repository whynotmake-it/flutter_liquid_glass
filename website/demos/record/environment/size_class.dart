import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _corner = find.byKey(const ValueKey('corner'));

final script = Script(
  seconds: 5.6,
  steps: [
    Drag(0.5, 2.3, _corner, by: const Offset(-470, 0), lift: 0.2),
    Drag(3.1, 4.7, _corner, by: const Offset(490, 0), lift: 0.2),
  ],
);
