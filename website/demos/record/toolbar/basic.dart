import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.4,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.heart)),
    Tap(1.7, find.byIcon(CupertinoIcons.slider_horizontal_3)),
    Tap(3.4, find.text('Done')),
    Tap(4.7, find.byIcon(CupertinoIcons.heart_fill)),
  ],
);
