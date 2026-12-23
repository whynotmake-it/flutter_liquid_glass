import 'package:glass_docs_demos/demos/split_view/parts.dart' show DrawerIcon;
import 'package:glass_docs_demos/script.dart';

final _button = find.byType(DrawerIcon);

final script = Script(
  seconds: 4,
  still: 1.4,
  steps: [Tap(0.6, _button), Tap(2.2, _button)],
);
