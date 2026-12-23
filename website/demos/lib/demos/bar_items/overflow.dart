import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LetterPage({super.key}) extends StatefulWidget {
  @override
  State<LetterPage> createState() => _LetterPageState();
}

class _LetterPageState() extends State<LetterPage> {
  var _editing = false;

  void _toggle() => setState(() => _editing = !_editing);

  static GlassBarButton _tool(
    IconData icon,
    String label, [
    GlassBarItemPriority priority = GlassBarItemPriority.normal,
  ]) => GlassBarButton(
    icon: Icon(icon),
    semanticLabel: label,
    visibilityPriority: priority,
    onPressed: () {},
  );

  // #docregion look
  static final _tools = [
    _tool(CupertinoIcons.bold, 'Bold'),
    _tool(CupertinoIcons.italic, 'Italic'),
    _tool(CupertinoIcons.link, 'Link'),
    _tool(CupertinoIcons.photo, 'Photo'),
    _tool(CupertinoIcons.table, 'Table'),
    _tool(CupertinoIcons.printer, 'Print', GlassBarItemPriority.low),
    _tool(
      CupertinoIcons.arrow_uturn_left,
      'Undo',
      GlassBarItemPriority.high,
    ),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: const Text('Letter'),
      trailing: _editing
          ? [
              ..._tools,
              GlassBarButton.prominent(
                icon: const Icon(CupertinoIcons.checkmark),
                semanticLabel: 'Done',
                visibilityPriority: GlassBarItemPriority.high,
                onPressed: _toggle,
              ),
            ]
          : [GlassBarButton(label: const Text('Edit'), onPressed: _toggle)],
    ),
    child: const Letter(),
  );
  // #enddocregion look
}

class const Letter({super.key}) extends StatelessWidget {
  static const _lines = [
    'Dear harbor master,',
    'The green boat by the fuel pump is ours. We know. We have been '
        'meaning to write.',
    'It will be gone by the end of the month, if the weather and my brother '
        'allow it.',
    'Thank you for the rope.',
  ];

  @override
  Widget build(BuildContext context) => GlassContentScroll(
    child: ListView(
      children: [
        Image(image: Photo.coast.image, height: 170, fit: BoxFit.cover),
        for (final line in _lines)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              line,
              style: const TextStyle(fontSize: 18, height: 1.4),
            ),
          ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: LetterPage(), frame: DemoFrame.phone, height: 540);
