import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  before: (tester) => tester.tap(find.text('Your ticket')),
  steps: [
    Drag(0.5, 1.3, find.text('Admit one'), by: const Offset(0, -120)),
    Drag(2.4, 3.1, find.text('Admit one'), by: const Offset(0, 60)),
  ],
);
