import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 1.95,
  fade: 0.3,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.heart_fill)),
    Tap(0.75, find.byIcon(CupertinoIcons.bell_fill)),
    Tap(1, find.byIcon(CupertinoIcons.arrow_2_circlepath)),
    Tap(1.25, find.byIcon(CupertinoIcons.flame_fill)),
    Tap(1.5, find.byIcon(CupertinoIcons.dot_radiowaves_left_right)),
    Tap(1.75, find.byIcon(CupertinoIcons.star_fill)),
    Tap(3.7, find.byIcon(CupertinoIcons.star_fill)),
    Tap(3.95, find.byIcon(CupertinoIcons.flame_fill)),
    Tap(4.3, find.byIcon(CupertinoIcons.dot_radiowaves_left_right)),
  ],
);
