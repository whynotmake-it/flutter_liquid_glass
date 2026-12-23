import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/picker/_card.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum Transport(final String title, final IconData icon, final Color color) {
  walk('Walk', CupertinoIcons.person_fill, GlassColors.systemGreen),
  tram('Tram', CupertinoIcons.tram_fill, GlassColors.systemOrange),
  bus('Bus', CupertinoIcons.bus, GlassColors.systemRed),
  car('Car', CupertinoIcons.car_fill, GlassColors.systemBlue),
  plane('Plane', CupertinoIcons.airplane, GlassColors.systemIndigo),
}

class const TransportPicker({super.key}) extends StatefulWidget {
  @override
  State<TransportPicker> createState() => _TransportPickerState();
}

class _TransportPickerState() extends State<TransportPicker> {
  var _by = Transport.tram;

  @override
  Widget build(BuildContext context) => GlassPicker(
    columns: [
      // #docregion look
      GlassPickerColumn.builder(
        count: Transport.values.length,
        value: _by.index,
        onChanged: (row) => setState(() => _by = Transport.values[row]),
        semanticLabel: 'Transport',
        rowLabel: (row) => Transport.values[row].title,
        itemBuilder: (context, row) {
          final Transport(:icon, :title, :color) = Transport.values[row];
          return SizedBox(
            width: 110,
            child: Row(
              spacing: 14,
              children: [
                Icon(icon, color: GlassDynamicColor.resolve(color, context)),
                Text(title),
              ],
            ),
          );
        },
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Card(width: 300, child: TransportPicker()),
  backdrop: Backdrop.coast,
  height: 420,
  zoom: 1.5,
);
