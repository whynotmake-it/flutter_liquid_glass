import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NotePage({super.key}) extends StatefulWidget {
  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState() extends State<NotePage> {
  final _focus = FocusNode();
  final _note = TextEditingController(
    text:
        'Rows from the window\n\n'
        '1  Tomatoes, two of each kind\n'
        '2  Basil and one marigold\n'
        '3  Peppers, once it is warm\n\n'
        'Turn the trays every other day.',
  );

  @override
  void dispose() {
    _focus.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _focus,
    builder: (context, page) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Seedlings'),
        trailing: [
          if (_focus.hasFocus)
            GlassBarItem.prominent(
              label: const Text('Done'),
              onPressed: _focus.unfocus,
            ),
        ],
      ),
      child: page!,
    ),
    child: SafeArea(
      child: GlassTextView(
        controller: _note,
        focusNode: _focus,
        semanticLabel: 'Note',
        style: const GlassTextViewStyle(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: NotePage(), frame: DemoFrame.phone);
