import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 3,
  steps: [
    Tap(0.5, find.text('New album')),
    const Type(1.5, 2.7, 'Coast walk'),
    Tap(3.6, find.text('Create')),
  ],
);
