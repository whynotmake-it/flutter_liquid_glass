import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/motion/own_control.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/moves/_gallery.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const KnobAndReplay({super.key}) extends StatefulWidget {
  @override
  State<KnobAndReplay> createState() => _KnobAndReplayState();
}

class _KnobAndReplayState() extends State<KnobAndReplay> {
  static const _size = Size.square(72);

  final _knob = KnobMotion();
  late final _recording = KnobRecording(_knob);
  late final _frame = _knob.select((knob) => knob.frameIn(_size));
  late final _interactions = [FollowInteraction(_recording)];

  @override
  void dispose() {
    _recording.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GallerySections(
    title: 'Knob',
    slivers: [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 250,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: Wallpaper.aurora.image, fit: BoxFit.cover),
              Center(
                child: MotionScope(
                  motion: _knob,
                  child: InputRegion(
                    interactions: _interactions,
                    semantics: const SemanticsProperties(label: 'Knob'),
                    child: SizedBox.fromSize(
                      size: _size,
                      child: GlassSurface.live(
                        frame: _frame,
                        glass: const Glass.clear(),
                        child: const Icon(
                          CupertinoIcons.move,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(child: Replay(recording: _recording)),
    ],
  );
}
// #enddocregion

const demo = Demo(child: KnobAndReplay(), frame: DemoFrame.phone, height: 700);
