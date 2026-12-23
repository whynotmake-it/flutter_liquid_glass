import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final _add = find.byIcon(CupertinoIcons.plus);

final script = Script(
  seconds: 4.5,
  fade: 0.4,
  still: 2.6,
  steps: [Tap(0.6, _add), Tap(1.4, _add), Tap(2.1, _add)],
);
