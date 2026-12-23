import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SensorsPage({super.key}) extends StatefulWidget {
  @override
  State<SensorsPage> createState() => _SensorsPageState();
}

class _SensorsPageState() extends State<SensorsPage> {
  static const _mint = Color(0xFF2FB47C);

  var _reads = 0;

  Future<void> _read() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _reads++);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Greenhouse')),
    child: GlassContentScroll(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          // #docregion look
          GlassSliverRefreshControl(
            onRefresh: _read,
            title: const Text('Reading the sensors'),
            style: const GlassRefreshControlStyle(
              color: _mint,
              titleTextStyle: TextStyle(color: _mint),
            ),
          ),
          // #enddocregion look
          SliverSafeArea(
            top: false,
            sliver: SliverToBoxAdapter(
              child: GlassListSection(
                children: [
                  for (final (icon, name, value) in [
                    (CupertinoIcons.thermometer, 'Air', '${21 + _reads} C'),
                    (CupertinoIcons.drop_fill, 'Humidity', '${64 - _reads} %'),
                    (
                      CupertinoIcons.sun_max_fill,
                      'Light',
                      '${810 + _reads} lx',
                    ),
                    (CupertinoIcons.wind, 'Vents', 'Closed'),
                  ])
                    GlassListRow(
                      leading: Icon(icon, color: _mint),
                      title: Text(name),
                      detail: Text(value),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: SensorsPage(), frame: DemoFrame.phone, height: 520);
