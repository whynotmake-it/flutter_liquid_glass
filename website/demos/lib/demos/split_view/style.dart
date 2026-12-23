import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/split_view/resize.dart'
    show NotePage, NotesPage;
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SandNotebook({super.key}) extends StatelessWidget {
  static const _amber = Color(0xFFC77512);

  @override
  // #docregion look
  Widget build(BuildContext context) => const GlassSplitView(
    resizable: true,
    style: GlassSplitViewStyle(
      primaryBackgroundColor: GlassDynamicColor.withBrightness(
        color: Color(0xFFFBEFDC),
        darkColor: Color(0xFF2E2416),
      ),
      sidebarButtonStyle: GlassBarItemStyle(
        foregroundColor: WidgetStatePropertyAll(_amber),
      ),
      dividerStyle: GlassColumnDividerStyle(
        grabberColor: WidgetStatePropertyAll(_amber),
        grabberSize: Size(6, 56),
      ),
    ),
    primary: NotesPage(),
    secondary: NotePage(),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SandNotebook(),
  frame: DemoFrame.window,
  height: 420,
);
