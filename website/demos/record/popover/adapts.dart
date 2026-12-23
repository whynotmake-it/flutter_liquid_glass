import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 1.7,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.bookmark)),
    Tap(2.4, find.text('A map of the bay')),
  ],
);
