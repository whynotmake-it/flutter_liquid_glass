import 'package:glass_docs_demos/demos/popover/adapts.dart' show ReaderPage;
import 'package:glass_docs_demos/stage.dart';

const demo = Demo(
  // #docregion
  child: ReaderPage(),
  // #enddocregion
  frame: DemoFrame.phone,
  backdrop: Backdrop.bloom,
  height: 470,
);
