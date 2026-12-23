import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.9,
  steps: [
    Press(0.5, 1, find.byIcon(CupertinoIcons.heart)),
    Press(2.1, 2.7, find.byIcon(CupertinoIcons.share)),
    Press(3.3, 3.7, find.byIcon(CupertinoIcons.heart)),
  ],
);
