import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 0,
  before: (tester) => tester.tap(find.byType(GlassButton)),
);
