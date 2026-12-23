import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CabinPage({super.key}) extends StatefulWidget {
  @override
  State<CabinPage> createState() => _CabinPageState();
}

class _CabinPageState() extends State<CabinPage> {
  var _charging = false;

  void _open(String title) => Navigator.of(context).push(
    GlassPageRoute<void>(
      builder: (context) => GlassPageScaffold(
        backgroundColor: GlassColors.systemGroupedBackground,
        navigationBar: GlassNavigationBar(title: Text(title)),
        child: const SizedBox.expand(),
      ),
    ),
  );

  Widget _device(IconData icon, Color color, String title, String detail) =>
      GlassListRow(
        leading: IconTile(icon: icon, color: color),
        title: Text(title),
        detail: Text(detail),
        accessories: const [GlassListAccessory.disclosureIndicator()],
        onPressed: () => _open(title),
      );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Cabin'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'Add a device',
          onPressed: () => _open('New device'),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              Image(image: Photo.alpine.image, height: 170, fit: BoxFit.cover),
              GlassListRow(
                title: const Text('Birch Lake'),
                subtitle: const Text('Clear until Sunday'),
                detail: const Text('-4 C'),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () => _open('Birch Lake'),
              ),
            ],
          ),
          GlassListSection(
            header: const Text('Warmth'),
            footer: const Text('The floor starts two hours before you arrive.'),
            children: [
              _device(
                CupertinoIcons.thermometer,
                GlassColors.systemOrange,
                'Living room',
                '19 C',
              ),
              _device(
                CupertinoIcons.flame_fill,
                GlassColors.systemRed,
                'Stove',
                'Off',
              ),
              _device(
                CupertinoIcons.square_stack_3d_up_fill,
                GlassColors.systemPink,
                'Floor',
                'Fri 16:00',
              ),
            ],
          ),
          // #docregion look
          GlassListSection(
            header: const Text('Power'),
            children: [
              _device(
                CupertinoIcons.sun_max_fill,
                GlassColors.systemYellow,
                'Roof',
                '1.2 kW',
              ),
              GlassListRow(
                leading: const IconTile(
                  icon: CupertinoIcons.car_detailed,
                  color: GlassColors.systemGreen,
                ),
                title: const Text('Charge the car'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _charging,
                      semanticLabel: 'Charge the car',
                      onChanged: (on) => setState(() => _charging = on),
                    ),
                  ),
                ],
                onPressed: () => setState(() => _charging = !_charging),
              ),
            ],
          ),
          // #enddocregion look
          GlassListSection(
            header: const Text('Doors'),
            children: [
              _device(
                CupertinoIcons.lock_fill,
                GlassColors.systemBlue,
                'Front door',
                'Locked',
              ),
              _device(
                CupertinoIcons.house_fill,
                GlassColors.systemIndigo,
                'Boathouse',
                'Locked',
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const IconTile({
  required final IconData icon,
  required final Color color,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: GlassDynamicColor.resolve(color, context),
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(8)),
    ),
    child: SizedBox.square(
      dimension: 30,
      child: Icon(icon, size: 18, color: const Color(0xFFFFFFFF)),
    ),
  );
}
// #enddocregion

const demo = Demo(child: CabinPage(), frame: DemoFrame.phone);
