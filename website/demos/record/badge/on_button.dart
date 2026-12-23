import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0,
  steps: [
    Tap(0.5, find.text('Add seeds')),
    Tap(1.1, find.text('Add seeds')),
    Tap(2.3, find.byIcon(CupertinoIcons.bag_fill)),
    Tap(3.4, find.text('Add seeds')),
  ],
);
