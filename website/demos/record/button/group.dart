import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 2.6,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.plus)),
    Tap(1, find.byIcon(CupertinoIcons.plus)),
    Tap(1.8, find.byIcon(CupertinoIcons.location_fill)),
    Tap(3.3, find.byIcon(CupertinoIcons.location_fill)),
  ],
);
