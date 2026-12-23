import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.35,
  steps: [
    Tap(0.4, find.text('Water the fern')),
    Tap(1.6, find.byIcon(CupertinoIcons.plus)),
    Tap(2.6, find.byIcon(CupertinoIcons.drop_fill)),
    Tap(4.3, find.textContaining('Watering')),
  ],
);
