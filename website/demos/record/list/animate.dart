import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0,
  steps: [
    Tap(0.7, find.byIcon(CupertinoIcons.eye_slash)),
    Tap(2.6, find.byIcon(CupertinoIcons.eye)),
  ],
);
