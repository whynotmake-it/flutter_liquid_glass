import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 0.2,
  steps: [
    Tap(0.6, find.text('Starred')),
    Tap(1.8, find.text('Archive')),
    Tap(3.2, find.text('Inbox')),
  ],
);
