import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 1.6,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.trash)),
    Tap(2.4, find.byType(Overlay), at: const Alignment(-0.8, -0.2)),
  ],
);
