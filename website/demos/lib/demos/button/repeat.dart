import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart' show MotionNumericText;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TeaTimer({super.key}) extends StatefulWidget {
  @override
  State<TeaTimer> createState() => _TeaTimerState();
}

class _TeaTimerState() extends State<TeaTimer> {
  var _seconds = 90;

  String get _time =>
      '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      SizedBox(
        width: 78,
        child: MotionNumericText(
          _time,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 36,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // #docregion look
      GlassButton(
        autorepeat: true,
        onPressed: () => setState(() => _seconds += 30),
        child: const Text('+30 s'),
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TeaTimer(),
  backdrop: Backdrop.city,
  height: 260,
  zoom: 2.2,
);
