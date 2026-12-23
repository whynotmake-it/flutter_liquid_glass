import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum BarTitle(final String name) {
  inline('In the row'),
  subtitle('With a line under it'),
  large('Large'),
  largeSubtitle('Large, with a line under it'),
  inBar('Large, in the row'),
}

class const NotebookPage({super.key}) extends StatefulWidget {
  @override
  State<NotebookPage> createState() => _NotebookPageState();
}

class _NotebookPageState() extends State<NotebookPage> {
  var _picked = BarTitle.large;

  // #docregion look
  static const _title = Text('Field notes');
  static const _note = Text('31 pages, 4 drawings');

  GlassNavigationBar get _bar => switch (_picked) {
    BarTitle.inline => const GlassNavigationBar(title: _title),
    BarTitle.subtitle => const GlassNavigationBar(
      title: _title,
      subtitle: _note,
    ),
    BarTitle.large => const GlassNavigationBar(largeTitle: _title),
    BarTitle.largeSubtitle => const GlassNavigationBar(
      largeTitle: _title,
      largeSubtitle: _note,
    ),
    BarTitle.inBar => const GlassNavigationBar(
      largeTitle: _title,
      largeTitleInBar: true,
    ),
  };
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: _bar,
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.alpine.image, height: 150, fit: BoxFit.cover),
          GlassListSection(
            header: const Text('Title'),
            children: [
              for (final title in BarTitle.values)
                GlassListRow(
                  title: Text(title.name),
                  accessories: [
                    if (title == _picked) const GlassListAccessory.checkmark(),
                  ],
                  onPressed: () => setState(() => _picked = title),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: NotebookPage(), frame: DemoFrame.phone, height: 620);
