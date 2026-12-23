import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 0,
  before: (tester) => tester.tap(find.byIcon(CupertinoIcons.info)),
);
