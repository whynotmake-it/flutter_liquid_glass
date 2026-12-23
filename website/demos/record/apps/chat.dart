import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 8,
  still: 1.9,
  fade: 0.5,
  steps: [
    Press(0.4, 1.4, find.textContaining('Two hours')),
    Tap(2.2, find.byIcon(CupertinoIcons.heart_fill)),
    Tap(3.2, find.byIcon(CupertinoIcons.plus)),
    Tap(4.2, find.text('Photos')),
    Tap(5, find.byType(GlassTextField)),
    const Type(5.2, 6.4, 'Packed it. This is where we swim on Saturday!'),
    Tap(6.7, find.byIcon(CupertinoIcons.arrow_up)),
  ],
);
