import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _photo = find.byWidgetPredicate(
  (widget) => widget is Image && widget.semanticLabel == 'Slow tide',
);

final script = Script(
  seconds: 4.6,
  still: 0.85,
  steps: [
    Tap(0.5, _photo),
    Drag(
      2.2,
      3.1,
      find.byType(Overlay),
      at: const Alignment(0, -0.5),
      by: const Offset(0, 260),
    ),
  ],
);
