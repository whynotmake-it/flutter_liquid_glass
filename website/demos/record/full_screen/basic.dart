import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.72,
  steps: [
    Tap(0.5, find.text('Boarding pass')),
    Tap(2.7, find.byIcon(CupertinoIcons.xmark)),
  ],
);
