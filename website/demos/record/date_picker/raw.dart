import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0.2,
  steps: [
    Tap(0.5, find.text('13')),
    Tap(1.4, find.text('21')),
    Tap(2.2, find.byIcon(CupertinoIcons.arrow_right_circle_fill)),
    Tap(3.4, find.byIcon(CupertinoIcons.arrow_left_circle_fill)),
  ],
);
