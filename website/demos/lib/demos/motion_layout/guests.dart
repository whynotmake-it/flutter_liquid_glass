import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Guests({super.key}) extends StatefulWidget {
  @override
  State<Guests> createState() => _GuestsState();
}

class _GuestsState() extends State<Guests> {
  static const _names = ['Ada', 'Bo', 'Cleo', 'Dag', 'Edda', 'Finn', 'Gus'];

  final _guests = _names.take(3).toList();

  // #docregion look
  static const _arrivals = LayoutPlanner.flip(
    animation: Spring.bouncy,
    insert: MotionPose(scale: 0.2, rotation: -1.2, opacity: 0),
    remove: MotionPose(offset: Offset(0, -54), blur: 6, opacity: 0),
  );

  Widget _row() => MotionLayout(
    planner: _arrivals,
    layoutBuilder: (context, guests) => Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: guests,
    ),
    children: [
      for (final name in _guests)
        GestureDetector(
          key: ValueKey(name),
          onTap: () => setState(() => _guests.remove(name)),
          child: _Badge(name),
        ),
    ],
  );
  // #enddocregion look

  void _invite() => setState(
    () => _guests.addAll(
      _names.where((name) => !_guests.contains(name)).take(1).toList(),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      SizedBox(width: 320, height: 104, child: Center(child: _row())),
      GlassButton(onPressed: _invite, child: const Text('Invite')),
    ],
  );
}
// #enddocregion

class const _Badge(final String name) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.only(left: 6, right: 16),
    decoration: ShapeDecoration(
      shape: const StadiumBorder(),
      color: GlassDynamicColor.resolve(
        GlassColors.secondarySystemGroupedBackground,
        context,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 9,
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HSVColor.fromAHSV(
              1,
              name.codeUnitAt(0) * 47 % 360,
              0.55,
              0.92,
            ).toColor(),
          ),
          child: Text(
            name[0],
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xD9000000),
            ),
          ),
        ),
        Text(
          name,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: GlassDynamicColor.resolve(GlassColors.label, context),
          ),
        ),
      ],
    ),
  );
}

const demo = Demo(child: Guests(), height: 400, zoom: 1.75);
