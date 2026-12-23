import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 1.6,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.square_stack)),
    Tap(2.2, find.text('Merzouga')),
    Press(3.3, 4.2, find.byIcon(CupertinoIcons.forward_end)),
    Tap(5.2, find.text('Back to the first')),
  ],
);
