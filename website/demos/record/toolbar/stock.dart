import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.4,
  still: 0.1,
  steps: [
    Drag(
      0.5,
      2.4,
      find.byIcon(CupertinoIcons.map),
      by: const Offset(50, 0),
      lift: 0.6,
    ),
  ],
);
