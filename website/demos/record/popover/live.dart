import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _pin = find.byIcon(CupertinoIcons.placemark);

final script = Script(
  seconds: 5.4,
  still: 2.2,
  before: (tester) => tester.tap(_pin),
  steps: [
    Drag(0.5, 2.2, _pin, by: const Offset(410, -210)),
    Drag(2.9, 4.6, _pin, by: const Offset(-410, 210)),
  ],
);
