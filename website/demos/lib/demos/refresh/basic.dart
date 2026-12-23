import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LettersPage({super.key}) extends StatefulWidget {
  @override
  State<LettersPage> createState() => _LettersPageState();
}

class _LettersPageState() extends State<LettersPage> {
  var _letters = [
    ('Mira', 'The seeds are here'),
    ('Oskar', 'Saturday at ten?'),
    ('Garden club', 'Minutes of the last meeting'),
    ('Ilse', 'Your blue pot is still with me'),
    ('Nils', 'Photos from the lake'),
  ];

  Future<void> _fetch() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() => _letters = [('Jonah', 'A letter of today'), ..._letters]);
  }

  // #docregion look
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Letters')),
    child: GlassContentScroll(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          GlassSliverRefreshControl(onRefresh: _fetch),
          SliverSafeArea(
            top: false,
            sliver: GlassSliverListSection(
              itemCount: _letters.length,
              itemBuilder: (context, i) => GlassListRow(
                leading: const Icon(CupertinoIcons.envelope_fill),
                title: Text(_letters[i].$1),
                subtitle: Text(_letters[i].$2),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: LettersPage(), frame: DemoFrame.phone, height: 600);
