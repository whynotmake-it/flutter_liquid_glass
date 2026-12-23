import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final _button = find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == 'GlassSidebarGlyph',
);

final script = Script(
  seconds: 6,
  still: 1.6,
  steps: [
    Tap(0.6, find.widgetWithText(GlassListRow, 'Dolomites')),
    Tap(1.8, _button),
    Tap(3.4, _button),
    Tap(4.7, find.widgetWithText(GlassListRow, 'Erg Chebbi')),
  ],
);
