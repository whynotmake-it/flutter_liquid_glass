import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0.2,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.italic)),
    Tap(1.5, find.byIcon(CupertinoIcons.bold)),
    Tap(2.6, find.byIcon(CupertinoIcons.bold)),
    Tap(3.6, find.byIcon(CupertinoIcons.italic)),
  ],
);
