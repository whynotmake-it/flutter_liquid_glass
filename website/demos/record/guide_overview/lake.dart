import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      1.9,
      find.text('Shore').first,
      by: const Offset(214, 0),
      curve: Curves.easeInOutSine,
    ),
    Tap(2.8, find.byIcon(CupertinoIcons.ellipsis)),
    Tap(4.4, find.byType(Image), at: const Alignment(0, 0.1)),
    Tap(5.2, find.text('Shore').first),
  ],
);
