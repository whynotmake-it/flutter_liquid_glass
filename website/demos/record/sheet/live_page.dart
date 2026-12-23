import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0,
  before: (tester) => tester.tap(find.byIcon(CupertinoIcons.drop)),
  steps: [
    Tap(0.6, find.byIcon(CupertinoIcons.flag)),
    Tap(1.9, find.byIcon(CupertinoIcons.sun_max)),
    Tap(3.2, find.byIcon(CupertinoIcons.drop)),
  ],
);
