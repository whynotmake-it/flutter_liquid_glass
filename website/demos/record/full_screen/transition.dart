import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.78,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.camera)),
    Tap(2.5, find.byIcon(CupertinoIcons.xmark)),
  ],
);
