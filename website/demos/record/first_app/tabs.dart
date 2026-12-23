import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 3.1,
  steps: [
    Drag(
      0.5,
      1.4,
      find.byIcon(CupertinoIcons.power).first,
      to: find.byIcon(CupertinoIcons.tree).first,
      curve: Curves.easeInOutSine,
    ),
    Drag(2.3, 3.1, find.text('Lavender'), by: const Offset(0, -190)),
    Tap(4.4, find.byIcon(CupertinoIcons.power).hitTestable()),
  ],
  fade: 0.3,
);
