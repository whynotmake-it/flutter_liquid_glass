import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runApp(const GreenhouseApp());
}

class const GreenhouseApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Greenhouse',
    color: const Color(0xFF34C759),
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(child: child!),
    home: const DevicesPage(),
  );
}

// #docregion look
class Device(
  final String name,
  final IconData icon,
  final Color color, {
  var bool on = false,
});

class const DevicesPage({super.key}) extends StatefulWidget {
  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState() extends State<DevicesPage> {
  final _water = [
    Device('Drip line', CupertinoIcons.drop_fill, GlassColors.systemBlue),
    Device('Mist', CupertinoIcons.cloud_drizzle_fill, GlassColors.systemTeal),
  ];
  final _climate = [
    Device('Roof vents', CupertinoIcons.wind, GlassColors.systemIndigo),
    Device('Heater', CupertinoIcons.flame_fill, GlassColors.systemOrange),
    Device(
      'Grow lights',
      CupertinoIcons.lightbulb_fill,
      GlassColors.systemYellow,
      on: true,
    ),
  ];

  Widget _row(Device device) => GlassListRow(
    leading: Icon(
      device.icon,
      color: GlassDynamicColor.resolve(device.color, context),
    ),
    title: Text(device.name),
    accessories: [
      GlassListAccessory.custom(
        GlassSwitch(
          value: device.on,
          onChanged: (on) => setState(() => device.on = on),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Devices')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Water'),
            children: [for (final device in _water) _row(device)],
          ),
          GlassListSection(
            header: const Text('Climate'),
            footer: const Text('The vents close when it rains.'),
            children: [for (final device in _climate) _row(device)],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion look
// #enddocregion

const demo = Demo(child: GreenhouseApp(), frame: DemoFrame.phone);
