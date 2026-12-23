import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripOptions({super.key}) extends StatefulWidget {
  @override
  State<TripOptions> createState() => _TripOptionsState();
}

class _TripOptionsState() extends State<TripOptions> {
  var _flexible = true;
  var _seat = 'Window';

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Lisbon'),
    children: [
      GlassListRow(
        title: const Text('Dates'),
        detail: const Text('May 4 - 9'),
        accessories: const [GlassListAccessory.disclosureIndicator()],
        onPressed: () {},
      ),
      // #docregion look
      GlassListRow(
        title: const Text('Night train'),
        subtitle: const Text('Leaves 21:43'),
        accessories: const [GlassListAccessory.checkmark()],
        onPressed: () {},
      ),
      GlassListRow(
        title: const Text('Hotel Alma'),
        accessories: [
          GlassListAccessory.detail(onPressed: () {}),
          const GlassListAccessory.disclosureIndicator(),
        ],
        onPressed: () {},
      ),
      GlassListRow(
        title: const Text('Flexible fare'),
        accessories: [
          GlassListAccessory.custom(
            GlassSwitch(
              value: _flexible,
              semanticLabel: 'Flexible fare',
              onChanged: (on) => setState(() => _flexible = on),
            ),
          ),
        ],
      ),
      // #enddocregion look
      GlassListRow(
        title: const Text('Seat'),
        accessories: [
          GlassListAccessory.custom(
            GlassPopUpButton<String>(
              value: _seat,
              menuChildren: const [
                GlassPopUpItem(value: 'Window', title: 'Window'),
                GlassPopUpItem(value: 'Aisle', title: 'Aisle'),
              ],
              onChanged: (seat) => setState(() => _seat = seat),
            ),
          ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: TripOptions()),
  height: 470,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
