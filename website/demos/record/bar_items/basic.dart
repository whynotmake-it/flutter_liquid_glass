import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 3.4,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.line_horizontal_3_decrease)),
    Tap(1.9, find.byIcon(CupertinoIcons.ellipsis)),
    Tap(4, find.byType(ListView), at: const Alignment(-0.6, 0.85)),
    Tap(5.2, find.byIcon(CupertinoIcons.line_horizontal_3_decrease)),
  ],
);
