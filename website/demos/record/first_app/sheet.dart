import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 2.6,
  fade: 0.4,
  before: (tester) async {
    await tester.tap(find.byIcon(CupertinoIcons.tree).first);
    await tester.pumpAndSettle();
  },
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.add)),
    Tap(1.5, find.byType(GlassTextField)),
    const Type(1.7, 2.5, 'Saffron'),
    Tap(3.2, find.byIcon(CupertinoIcons.check_mark)),
  ],
);
