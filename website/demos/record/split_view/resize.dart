import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _divider = find.byType(GlassColumnDivider);
final _button = find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == 'GlassSidebarGlyph',
);

final script = Script(
  seconds: 6.6,
  still: 1.8,
  steps: [
    Drag(0.5, 1.7, _divider, by: const Offset(140, 0)),
    Drag(2.4, 3.6, _divider, by: const Offset(-330, 0), lift: 0.4),
    Tap(4.6, _button),
    Drag(5.3, 5.9, _divider, by: const Offset(-140, 0), lift: 0.05),
  ],
);
