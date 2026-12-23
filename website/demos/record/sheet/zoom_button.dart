import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.8,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.drop_fill)),
    Tap(2.5, find.byType(Overlay), at: const Alignment(0, -0.75)),
  ],
);
