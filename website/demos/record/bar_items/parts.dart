import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.1,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.drop)),
    Tap(1.6, find.byIcon(CupertinoIcons.sun_max)),
    Tap(3, find.byIcon(CupertinoIcons.map)),
  ],
);
