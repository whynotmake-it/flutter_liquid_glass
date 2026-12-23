import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 0.1,
  steps: [
    Press(0.5, 1.3, find.byIcon(CupertinoIcons.qrcode)),
    Press(1.9, 2.7, find.byIcon(CupertinoIcons.person_2)),
  ],
);
