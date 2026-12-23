import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _page = find.byType(CustomScrollView);

final script = Script(
  seconds: 6,
  steps: [
    Drag(0.6, 1.3, _page, by: const Offset(0, -330), lift: 0.05),
    Drag(3.1, 3.7, _page, by: const Offset(0, 640), lift: 0.05),
  ],
);
