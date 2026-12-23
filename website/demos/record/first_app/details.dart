import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 3.2,
  before: (tester) async {
    await tester.tap(find.byIcon(CupertinoIcons.tree).first);
    await tester.pumpAndSettle();
  },
  steps: [
    Tap(0.5, find.text('Lavender')),
    Tap(1.9, find.text('Water now')),
    Drag(
      4.6,
      5.1,
      find.byType(GlassPageScaffold).hitTestable(),
      at: const Alignment(-0.98, 0.2),
      by: const Offset(320, 0),
      curve: Curves.easeIn,
    ),
  ],
  fade: 0.3,
);
