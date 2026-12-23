import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/drop_search.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 2.4,
  steps: [
    Tap(0.5, find.byType(DropSearch)),
    const Type(1.3, 1.9, 'Sir'),
    Tap(3, find.byType(GlassClearButton)),
    Do(3.8, (_) => FocusManager.instance.primaryFocus?.unfocus()),
  ],
);
