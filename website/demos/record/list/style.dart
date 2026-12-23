import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 0.2,
  steps: [
    Press(0.5, 1, find.text('Cortado')),
    Press(1.8, 2.3, find.text('Cold brew')),
  ],
);
