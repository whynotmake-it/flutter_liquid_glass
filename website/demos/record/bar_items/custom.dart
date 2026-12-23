import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 0.1,
  steps: [
    Tap(0.6, find.byIcon(CupertinoIcons.play_fill)),
    Tap(2.2, find.byIcon(CupertinoIcons.pause_fill)),
  ],
);
