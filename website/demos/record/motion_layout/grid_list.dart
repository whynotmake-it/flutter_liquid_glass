import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final _list = find.descendant(
  of: find.byType(GlassSegmentedControl<bool>),
  matching: find.byIcon(CupertinoIcons.list_bullet),
);
final _grid = find.descendant(
  of: find.byType(GlassSegmentedControl<bool>),
  matching: find.byIcon(CupertinoIcons.square_grid_2x2),
);

final script = Script(
  seconds: 5,
  still: 2,
  steps: [
    Tap(0.5, _list),
    Tap(2.3, _grid),
    Tap(2.55, _list),
    Tap(2.85, _grid),
  ],
);
