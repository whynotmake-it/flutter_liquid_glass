import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';
import 'package:glass_docs_demos/stage.dart';

final script = Script(
  seconds: 0,
  before: (tester) => tester.runAsync(
    () => precacheImage(
      ResizeImage(Photo.coast.image, height: 95),
      tester.element(find.byType(Row).first),
    ),
  ),
);
