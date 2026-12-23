import 'package:apple_liquid_glass/apple_liquid_glass.dart';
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

class const DevicesPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Devices')),
    child: Center(
      child: GlassButton.prominent(
        onPressed: () => debugPrint('Looking around'),
        child: const Text('Find devices'),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: GreenhouseApp(), frame: DemoFrame.phone);
