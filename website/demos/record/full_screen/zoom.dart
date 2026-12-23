import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _photo = find.byWidgetPredicate(
  (widget) => widget is Image && widget.semanticLabel == 'Alpine lake',
);

final script = Script(
  seconds: 4.8,
  still: 2.9,
  steps: [
    Tap(0.5, _photo),
    Drag(
      2.1,
      3.2,
      find.byType(Overlay),
      at: const Alignment(0.1, -0.2),
      by: const Offset(30, 260),
    ),
  ],
);
