import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _page = find.byType(ListView);

final script = Script(
  seconds: 7.5,
  steps: [
    Tap(0.6, find.byIcon(CupertinoIcons.chevron_right)),
    Tap(1.9, find.byIcon(CupertinoIcons.chevron_left)),
    Drag(2.9, 3.6, _page, by: const Offset(0, -420), lift: 0.05),
    Drag(4.7, 5.3, _page, by: const Offset(0, 640), lift: 0.05),
  ],
);
