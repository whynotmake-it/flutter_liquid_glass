import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_ink.dart';
import 'package:glass_docs_demos/script.dart';

Finder _task(String title) => find.byWidgetPredicate(
  (widget) => widget is PaperTask && widget.title == title,
);

final script = Script(
  seconds: 6,
  still: 0,
  fade: 0.4,
  steps: [
    Tap(0.4, find.byType(PaperCalendar), at: const Alignment(-0.26, 0.2)),
    Press(1.2, 1.4, _task('Call the framer')),
    Drag(2, 2.7, _task('Dentist at 4'), by: const Offset(-110, 0)),
    Tap(3.2, find.byType(PaperCalendar), at: const Alignment(0.95, 0.9)),
    Tap(3.6, find.byType(TallyStepper), at: const Alignment(0.8, 0)),
    Drag(
      4.1,
      5.1,
      find.byType(PencilSlider),
      at: const Alignment(-0.14, 0),
      by: const Offset(110, 0),
    ),
  ],
);
