import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 1.6,
  steps: [
    Tap(0.5, find.text('Delete trip')),
    Drag(1.8, 3.2, find.text('Delete'), to: find.text('Cancel'), lift: 0.4),
  ],
);
