import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoCaption({super.key}) extends StatefulWidget {
  @override
  State<PhotoCaption> createState() => _PhotoCaptionState();
}

class _PhotoCaptionState() extends State<PhotoCaption> {
  final _caption = TextEditingController(text: 'Last ferry at nine');

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTextField(
    controller: _caption,
    semanticLabel: 'Caption',
    textAlign: TextAlign.center,
    style: GlassTextField.styleFrom(
      foregroundColor: const Color(0xFFFFFFFF),
      cursorColor: const Color(0xFFFFFFFF),
      textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PhotoCaption(),
  backdrop: Backdrop.coast,
  height: 440,
  zoom: 2.5,
  padding: EdgeInsets.fromLTRB(24, 90, 24, 0),
);
