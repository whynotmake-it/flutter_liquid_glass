import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.76,
  fade: 0.4,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.plus)),
    Tap(1.6, find.text('Return the drill')),
    Tap(2.4, find.text('Call the framer')),
    Tap(2.6, find.byIcon(CupertinoIcons.plus)),
    Tap(3.5, find.text('Book the ferry')),
  ],
);
