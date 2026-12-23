import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0,
  steps: [
    Press(0.4, 1.1, find.text('Regular')),
    Press(1.4, 2.1, find.text('Prominent')),
    Press(2.4, 3.1, find.text('Clear')),
    Press(3.4, 4.1, find.text('Prominent clear')),
  ],
);
