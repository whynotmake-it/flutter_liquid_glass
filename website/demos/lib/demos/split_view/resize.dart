import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Notebook({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => const GlassSplitView(
    resizable: true,
    primaryWidth: GlassWidthRange(minimum: 240, preferred: 320, maximum: 480),
    primary: NotesPage(),
    secondary: NotePage(),
  );
  // #enddocregion look
}

class const NotesPage({super.key}) extends StatelessWidget {
  static const _notes = {
    'Fig tree': 'Under fleece until March',
    'Long walk': 'Lower path, two hours, tea after',
    'Bread number nine': 'Better crust, still flat',
    'Winter reading': 'Three spines from the box',
    'Paint for the hall': 'The green one, matte',
  };

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Notes')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final MapEntry(key: title, value: line) in _notes.entries)
                GlassListRow(
                  title: Text(title),
                  subtitle: Text(line),
                  selected: title == 'Long walk',
                  onPressed: () {},
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const NotePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Long walk'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.square_pencil),
          semanticLabel: 'New note',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.alpine.image, height: 330, fit: BoxFit.cover),
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Snow on the pass, so we took the lower path along the river. '
              'Two hours to the hut, one back with the wind behind us, and '
              'tea at the station before the last train.',
              style: TextStyle(fontSize: 19, height: 1.45),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Notebook(),
  frame: DemoFrame.window,
  height: 560,
);
