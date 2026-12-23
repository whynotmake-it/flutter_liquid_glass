import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.8,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.paintbrush_fill)),
    Tap(2.1, find.byIcon(CupertinoIcons.drop_fill)),
    Tap(4, find.byIcon(CupertinoIcons.drop_fill)),
  ],
);
