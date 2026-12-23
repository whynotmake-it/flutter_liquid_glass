import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/split_view/resize.dart'
    show NotePage, NotesPage;
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DrawerNotebook({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSplitView(
    sidebarButtonBuilder: (context, details) => Semantics(
      button: true,
      label: details.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: details.toggle,
        child: SizedBox(
          width: 56,
          height: 44,
          child: Center(child: DrawerIcon(open: details.shown)),
        ),
      ),
    ),
    primary: const NotesPage(),
    secondary: const NotePage(),
  );
  // #enddocregion look
}

class const DrawerIcon({required final bool open, super.key})
    extends StatelessWidget {
  static const _teal = Color(0xFF0E8C7F);
  static const _corners = BorderRadius.all(Radius.circular(5));

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 27,
    height: 21,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: _teal, width: 2),
        borderRadius: _corners,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
          width: open ? 14 : 5,
          decoration: const BoxDecoration(color: _teal, borderRadius: _corners),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: DrawerNotebook(),
  frame: DemoFrame.window,
  height: 420,
);
