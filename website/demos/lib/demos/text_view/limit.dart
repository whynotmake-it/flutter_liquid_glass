import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PostcardText({super.key}) extends StatefulWidget {
  @override
  State<PostcardText> createState() => _PostcardTextState();
}

class _PostcardTextState() extends State<PostcardText> {
  static const _limit = 90;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => SizedBox(
    height: 130,
    child: ListenableBuilder(
      listenable: _text,
      builder: (context, _) => GlassTextField(
        controller: _text,
        placeholder: 'Write to Ana...',
        helperText: '${_limit - _text.text.characters.length} characters left',
        maxLength: _limit,
        maxLines: null,
        expands: true,
        keyboardType: TextInputType.multiline,
        style: GlassTextField.styleFrom(
          borderStyle: GlassTextFieldBorderStyle.roundedRect,
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: PostcardText(), height: 380, zoom: 2);
