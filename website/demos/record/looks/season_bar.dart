import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.68,
  steps: [
    Drag(
      0.5,
      2.6,
      find.byIcon(CupertinoIcons.tree),
      to: find.byIcon(CupertinoIcons.snow),
      lift: 0.3,
    ),
    Tap(3.6, find.byIcon(CupertinoIcons.tree)),
  ],
);
