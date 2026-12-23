import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 2,
  steps: [Tap(0.6, find.text('14A')), Tap(3, find.text('14A'))],
);
