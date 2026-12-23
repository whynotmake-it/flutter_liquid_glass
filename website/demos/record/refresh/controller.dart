import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 1.4,
  steps: [Tap(0.5, find.byIcon(CupertinoIcons.arrow_clockwise))],
);
