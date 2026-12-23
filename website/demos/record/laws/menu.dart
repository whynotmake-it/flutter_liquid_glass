import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/menu.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.78,
  steps: [
    Tap(0.5, find.byType(BareMenu), at: const Alignment(0.7, -0.75)),
    Tap(2.4, find.byType(BareMenu), at: const Alignment(0.7, -0.75)),
  ],
);
