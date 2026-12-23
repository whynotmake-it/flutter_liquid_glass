import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecordShelf({super.key}) extends StatefulWidget {
  @override
  State<RecordShelf> createState() => _RecordShelfState();
}

class _RecordShelfState() extends State<RecordShelf> {
  static const _records = {
    Photo.dunes: 'Long Shadow',
    Photo.coast: 'Salt Water Radio',
    Photo.aurora: 'Northern Static',
    Photo.bloom: 'Ranunculus',
  };

  final _shelf = MotionNamespace(debugLabel: 'shelf');
  var _playing = Photo.aurora;

  // #docregion look
  Widget _cover(Photo record, {required double corner}) => Matched(
    key: ValueKey(record),
    id: record,
    namespace: _shelf,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(corner),
      child: Image(image: record.image, fit: BoxFit.cover),
    ),
  );

  void _play(Photo record) => withSpring(
    const Spring(duration: 0.55, bounce: 0.2),
    () => setState(() => _playing = record),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox.square(dimension: 178, child: _cover(_playing, corner: 24)),
      const SizedBox(height: 12),
      MotionContentTransition(
        child: _Title(_records[_playing]!, key: ValueKey(_playing)),
      ),
      const SizedBox(height: 18),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          for (final record in _records.keys)
            GestureDetector(
              onTap: () => _play(record),
              child: _Slot(
                child: record == _playing ? null : _cover(record, corner: 10),
              ),
            ),
        ],
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

class const _Title(final String title, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    title,
    style: TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      color: GlassDynamicColor.resolve(GlassColors.label, context),
    ),
  );
}

class const _Slot({final Widget? child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 56,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: GlassDynamicColor.resolve(
          GlassColors.tertiarySystemFill,
          context,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: RecordShelf()),
  height: 480,
  zoom: 1.4,
);
