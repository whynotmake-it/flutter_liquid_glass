import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NotesPage({super.key}) extends StatefulWidget {
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState() extends State<NotesPage> {
  static const _notes = [
    ('Ferry times', '07:10, 09:40, 16:25'),
    ('Books to give back', 'Two, both late'),
    ('Paint for the door', 'RAL 6005, one liter'),
    ('Fern', 'Away from the radiator'),
    ('Birthday', 'Ada, 3 March. Not a scarf again'),
    ('Mushroom place', 'Not writing this down'),
    ('Wi-Fi in the hut', 'There is none'),
    ('Bread', '500 g flour, 350 g water, a night'),
  ];

  // #docregion look
  final _search = GlassSearchController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Notes')),
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          semanticLabel: 'Filter',
          onPressed: () {},
        ),
        GlassBarItem.search(controller: _search),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.square_pencil),
          semanticLabel: 'New note',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListenableBuilder(
        listenable: _search,
        builder: (context, _) => ListView(
          children: [
            for (final (title, note) in _notes)
              if (title.toLowerCase().contains(_search.text.toLowerCase()))
                GlassListRow(title: Text(title), subtitle: Text(note)),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: NotesPage(), frame: DemoFrame.phone, height: 640);
