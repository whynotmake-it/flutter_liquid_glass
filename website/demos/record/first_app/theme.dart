import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 9.4,
  still: 2.35,
  fade: 0.4,
  steps: [
    Tap(0.5, find.byType(GlassSwitch).first),
    Drag(
      1.6,
      2.6,
      find.byIcon(CupertinoIcons.power).first,
      to: find.byIcon(CupertinoIcons.tree).first,
      curve: Curves.easeInOutSine,
    ),
    Tap(3.7, find.byIcon(CupertinoIcons.add)),
    Tap(4.7, find.byType(GlassTextField)),
    const Type(4.9, 5.6, 'Saffron'),
    Tap(6.3, find.byIcon(CupertinoIcons.check_mark)),
  ],
);
