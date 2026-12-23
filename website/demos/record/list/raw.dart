import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.8,
  still: 0.8,
  steps: [
    Press(0.5, 1, find.text('Madrid')),
    Press(2, 2.4, find.text('Coimbra')),
  ],
);
