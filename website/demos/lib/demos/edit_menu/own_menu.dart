import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ReaderPage({super.key}) extends StatefulWidget {
  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState() extends State<ReaderPage> {
  final _text = MarkedText(
    'By noon the wind had turned the whole shore silver, and nobody spoke of '
    'going home.',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTextField(
    controller: _text,
    readOnly: true,
    maxLines: null,
    contextMenuBuilder: _menu,
    style: GlassTextField.styleFrom(
      foregroundColor: const Color(0xFFFFFFFF),
      cursorColor: const Color(0xFFFFD23F),
      textStyle: const TextStyle(
        fontSize: 21,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  // #docregion look
  Widget _menu(BuildContext context, EditableTextState field) {
    final anchors = field.contextMenuAnchors;
    void act(VoidCallback action) {
      action();
      field.hideToolbar();
    }

    return CustomSingleChildLayout(
      delegate: TextSelectionToolbarLayoutDelegate(
        anchorAbove: anchors.primaryAnchor,
        anchorBelow: anchors.secondaryAnchor ?? anchors.primaryAnchor,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: GlassSurface(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final color in const [
                Color(0xFFFFD23F),
                Color(0xFF7BE0AD),
                Color(0xFFFF9EC4),
              ])
                GlassButton.plain(
                  onPressed: () => act(() => _text.mark(color)),
                  semanticLabel: 'Highlight',
                  child: Icon(CupertinoIcons.circle_fill, color: color),
                ),
              GlassButton.plain(
                onPressed: () => act(
                  () => field.copySelection(SelectionChangedCause.toolbar),
                ),
                style: GlassButton.styleFrom(
                  foregroundColor: const Color(0xFFFFFFFF),
                ),
                child: const Text('Copy'),
              ),
            ],
          ),
        ),
      ),
    );
  }
  // #enddocregion look
}

class MarkedText extends TextEditingController {
  MarkedText(String text) : super(text: text);

  var _range = TextRange.empty;
  Color? _color;

  void mark(Color? color) {
    _range = selection;
    _color = color;
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) => _range.isValid && _color != null
      ? TextSpan(
          style: style,
          children: [
            TextSpan(text: _range.textBefore(text)),
            TextSpan(
              text: _range.textInside(text),
              style: TextStyle(
                backgroundColor: _color,
                color: const Color(0xFF000000),
              ),
            ),
            TextSpan(text: _range.textAfter(text)),
          ],
        )
      : TextSpan(style: style, text: text);
}
// #enddocregion

const demo = Demo(
  child: ReaderPage(),
  backdrop: Backdrop.aurora,
  height: 440,
  zoom: 2,
  padding: EdgeInsets.fromLTRB(24, 60, 24, 0),
);
