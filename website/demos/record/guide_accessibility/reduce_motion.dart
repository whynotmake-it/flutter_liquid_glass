import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _more = find.byType(GlassMenuAnchor);
final _switch = find.byType(GlassSwitch);

final script = Script(
  seconds: 5.6,
  still: 3.6,
  steps: [
    Tap(0.5, _more.first),
    Tap(0.5, _more.last),
    Tap(1.7, find.text('Share').first),
    Tap(1.7, find.text('Share').last),
    Drag(2.8, 4.6, _switch.first, by: const Offset(34, 0), lift: 0.8),
    Drag(2.8, 4.6, _switch.last, by: const Offset(34, 0), lift: 0.8),
  ],
  fade: 0.4,
);
