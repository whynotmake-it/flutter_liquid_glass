import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final Finder _pin = find.byIcon(CupertinoIcons.location_solid);

final script = Script(
  seconds: 6,
  before: (tester) => tester.pump(const Duration(seconds: 1)),
  steps: [
    Drag(0.6, 1.4, _pin, by: const Offset(150, 150)),
    Drag(2.4, 3.2, _pin, by: const Offset(80, -90)),
    Drag(4.2, 5, _pin, by: const Offset(-230, -60)),
  ],
);
