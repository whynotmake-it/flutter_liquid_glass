import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 0.8,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.bookmark)),
    Tap(2.4, find.byIcon(CupertinoIcons.xmark)),
  ],
);
