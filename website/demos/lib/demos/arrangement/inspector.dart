import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Editor({super.key}) extends StatefulWidget {
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState() extends State<Editor> {
  final _warmth = ValueNotifier(0.35);

  @override
  void dispose() {
    _warmth.dispose();
    super.dispose();
  }

  // #docregion look
  @override
  Widget build(BuildContext context) => GlassArrangement(
    layout: const GlassArrangementLayout.split(
      secondary: GlassSplitProperties(
        width: GlassDimensionRange(preferred: GlassDimension.absolute(340)),
      ),
    ),
    primary: Canvas(_warmth),
    secondary: Navigator(
      onGenerateRoute: (settings) =>
          GlassPageRoute<void>(builder: (context) => Inspector(_warmth)),
    ),
  );
  // #enddocregion look
}

class const Canvas(final ValueListenable<double> warmth, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: warmth,
    builder: (context, value, child) => ColorFiltered(
      colorFilter: ColorFilter.mode(
        Color.lerp(const Color(0x00FF8A00), const Color(0x99FF8A00), value)!,
        BlendMode.softLight,
      ),
      child: child,
    ),
    child: SizedBox.expand(
      child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
    ),
  );
}

class const Inspector(final ValueNotifier<double> warmth, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: const Text('Adjust'),
      trailing: [
        GlassBarItem.prominent(
          icon: const Icon(CupertinoIcons.checkmark),
          semanticLabel: 'Done',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Warmth'),
            children: [
              GlassListRow(
                child: ValueListenableBuilder(
                  valueListenable: warmth,
                  builder: (context, value, _) => GlassSlider(
                    value: value,
                    semanticLabel: 'Warmth',
                    onChanged: (value) => warmth.value = value,
                  ),
                ),
              ),
            ],
          ),
          const GlassListSection(
            header: Text('Photo'),
            children: [
              GlassListRow(title: Text('Taken'), detail: Text('June 14')),
              GlassListRow(title: Text('Lens'), detail: Text('24 mm')),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Editor(),
  frame: DemoFrame.window,
  height: 500,
);
