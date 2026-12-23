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

// #docregion look
const moss = GlassDynamicColor.withBrightness(
  color: Color(0xFF47702F),
  darkColor: Color(0xFFA3CF7F),
);
const paper = GlassDynamicColor.withBrightness(
  color: Color(0xFFEFEDE1),
  darkColor: Color(0xFF11160E),
);
const card = GlassDynamicColor.withBrightness(
  color: Color(0xFFFCFAF2),
  darkColor: Color(0xFF1F271A),
);

final greenhouseTheme = GlassThemeData(
  primaryColor: moss,
  colorScheme: const GlassColorScheme(
    label: GlassDynamicColor.withBrightness(
      color: Color(0xFF232B1C),
      darkColor: Color(0xFFF0F3E8),
    ),
  ),
  styles: [
    GlassNavigationBar.styleFrom(foregroundColor: moss),
    GlassListSection.styleFrom(backgroundColor: card),
    GlassSwitch.styleFrom(activeTrackColor: moss),
  ],
);

class const GreenhouseApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Greenhouse',
    color: moss.color,
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(
      theme: greenhouseTheme,
      child: GlassToaster(child: child!),
    ),
    home: GlassTabScaffold(
      tabs: [
        GlassTab(
          id: 'devices',
          icon: const Icon(CupertinoIcons.power),
          label: const Text('Devices'),
          builder: (context) => const DevicesPage(),
        ),
        GlassTab(
          id: 'beds',
          icon: const Icon(CupertinoIcons.tree),
          label: const Text('Beds'),
          builder: (context) => const BedsPage(),
        ),
      ],
    ),
  );
}

// #enddocregion look

class const Bed(final String name, final int moisture, final Color color);

const planted = [
  Bed('Tomatoes', 41, GlassColors.systemRed),
  Bed('Lemons', 68, GlassColors.systemYellow),
  Bed('Basil', 35, GlassColors.systemGreen),
  Bed('Lavender', 22, GlassColors.systemPurple),
  Bed('Carrots', 57, GlassColors.systemOrange),
  Bed('Blueberries', 73, GlassColors.systemIndigo),
  Bed('Radishes', 49, GlassColors.systemPink),
  Bed('Mint', 80, GlassColors.systemMint),
  Bed('Cress', 64, GlassColors.systemTeal),
  Bed('Beans', 52, GlassColors.systemBrown),
];

class const BedsPage({super.key}) extends StatefulWidget {
  @override
  State<BedsPage> createState() => _BedsPageState();
}

class _BedsPageState() extends State<BedsPage> {
  final _add = MotionSource();
  final _beds = [...planted];

  Future<void> _plant() async {
    final name = await showGlassSheet<String>(
      context: context,
      source: _add,
      detents: const [GlassSheetDetent.medium],
      builder: (context) => const NewBedSheet(),
    );
    if (name == null || !mounted) return;
    setState(() => _beds.insert(0, Bed(name, 100, GlassColors.systemCyan)));
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: paper,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Beds'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'New bed',
          zoomSource: _add,
          onPressed: _plant,
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Soil moisture'),
            ids: _beds,
            children: [
              for (final bed in _beds)
                GlassListRow(
                  leading: Icon(
                    CupertinoIcons.circle_fill,
                    color: GlassDynamicColor.resolve(bed.color, context),
                  ),
                  title: Text(bed.name),
                  detail: Text('${bed.moisture}%'),
                  accessories: const [GlassListAccessory.disclosureIndicator()],
                  onPressed: () => GlassTabStack.of(context).push(
                    GlassPage(title: bed.name, child: BedPage(bed)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const NewBedSheet({super.key}) extends StatefulWidget {
  @override
  State<NewBedSheet> createState() => _NewBedSheetState();
}

class _NewBedSheetState() extends State<NewBedSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('New bed'),
      leading: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Cancel',
          onPressed: () => Navigator.pop(context),
        ),
      ],
      trailing: [
        GlassBarButton.prominent(
          icon: const Icon(CupertinoIcons.check_mark),
          semanticLabel: 'Plant',
          onPressed: _done,
        ),
      ],
    ),
    child: ListView(
      children: [
        GlassListSection(
          footer: const Text('Freshly planted beds start at 100%.'),
          children: [
            GlassTextFieldRow(
              field: GlassTextField(
                controller: _name,
                placeholder: 'What grows in it',
                autofocus: true,
                onSubmitted: (_) => _done(),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class const BedPage(final Bed bed, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: paper,
    navigationBar: GlassNavigationBar(title: Text(bed.name)),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Soil'),
            children: [
              GlassListRow(
                title: const Text('Moisture'),
                detail: Text('${bed.moisture}%'),
              ),
              const GlassListRow(
                title: Text('Last watered'),
                detail: Text('Yesterday'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(GlassListSection.margin),
            child: GlassButton.prominent(
              onPressed: () => showGlassToast(
                context: context,
                builder: (context, toast) =>
                    GlassToast(title: Text('${bed.name} watered')),
              ),
              child: const Text('Water now'),
            ),
          ),
        ],
      ),
    ),
  );
}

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
    backgroundColor: paper,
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
// #enddocregion

const demo = Demo(child: GreenhouseApp(), frame: DemoFrame.phone);
