import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 0.74,
  steps: [
    Tap(0.5, find.text('Invite')),
    Tap(1.2, find.text('Invite')),
    Tap(2.5, find.text('Dag')),
    Tap(3.4, find.text('Edda')),
  ],
);
