import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 0,
  before: (tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  },
);
