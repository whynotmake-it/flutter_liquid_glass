import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.8,
  steps: [
    Tap(0.5, find.text('New trip')),
    Tap(2.7, find.byIcon(CupertinoIcons.checkmark)),
  ],
);
