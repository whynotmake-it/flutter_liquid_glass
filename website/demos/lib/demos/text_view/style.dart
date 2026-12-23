import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LyricSheet({super.key}) extends StatefulWidget {
  @override
  State<LyricSheet> createState() => _LyricSheetState();
}

class _LyricSheetState() extends State<LyricSheet> {
  final _lyrics = TextEditingController(
    text:
        'Late trains, low rain\n'
        'Your name on the glass\n'
        'I count the lights',
  );

  @override
  void dispose() {
    _lyrics.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFF17132B),
      borderRadius: BorderRadius.circular(22),
    ),
    child: SizedBox(
      height: 150,
      child: GlassTextView(
        controller: _lyrics,
        style: const GlassTextViewStyle(
          textStyle: WidgetStatePropertyAll(
            TextStyle(
              color: Color(0xFFFFC7E3),
              fontSize: 22,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          cursorColor: WidgetStatePropertyAll(Color(0xFFFF5CA8)),
          padding: EdgeInsets.fromLTRB(22, 20, 22, 20),
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: LyricSheet(), height: 400, zoom: 2.1);
