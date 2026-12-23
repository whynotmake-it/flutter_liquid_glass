import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Composer({super.key}) extends StatefulWidget {
  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState() extends State<Composer> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSurface(
    shape: const LiquidRoundedSuperellipse(radius: 24),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 13, 8, 13),
            child: GlassTextField(
              controller: _message,
              placeholder: 'Message',
              minLines: 1,
              maxLines: 4,
            ),
          ),
        ),
        ListenableBuilder(
          listenable: _message,
          builder: (context, _) => GlassButton.plain(
            onPressed: _message.text.isEmpty ? null : _message.clear,
            semanticLabel: 'Send',
            child: const Icon(CupertinoIcons.arrow_up_circle_fill, size: 32),
          ),
        ),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Composer(),
  backdrop: Backdrop.coast,
  height: 380,
  zoom: 2,
);
