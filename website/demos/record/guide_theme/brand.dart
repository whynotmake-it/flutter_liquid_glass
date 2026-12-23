import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2.1,
  steps: [
    Tap(1, find.byIcon(CupertinoIcons.paintbrush)),
    Tap(2.3, find.byType(GlassSwitch)),
    Tap(3.3, find.byType(GlassSwitch)),
    Tap(4.4, find.byIcon(CupertinoIcons.paintbrush)),
  ],
);
