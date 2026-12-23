import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A mailbox whose toolbar holds a search between two items: a tap on the
/// field takes the focus and the platform's keyboard, and the search's row
/// rides up over it.
class const ToolbarSearchPage({super.key}) extends StatefulWidget {
  @override
  State<ToolbarSearchPage> createState() => _ToolbarSearchPageState();
}

class _ToolbarSearchPageState() extends State<ToolbarSearchPage> {
  final _search = GlassSearchController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(
      automaticallyImplyLeading: false,
      title: Text('Mail'),
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          semanticLabel: 'Filter',
          onPressed: () {},
        ),
        GlassBarItem.search(
          controller: _search,
          field: GlassSearchField(
            controller: _search,
            placeholder: 'Search mail',
          ),
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.square_pencil),
          semanticLabel: 'Compose',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (var i = 1; i <= 30; i++)
                GlassListRow(
                  title: Text('Message $i'),
                  subtitle: const Text('Tomorrow at the greenhouse'),
                  onPressed: () {},
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
