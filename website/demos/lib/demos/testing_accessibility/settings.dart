import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SettingsTour({super.key}) extends StatefulWidget {
  @override
  State<SettingsTour> createState() => _SettingsTourState();
}

class _SettingsTourState() extends State<SettingsTour> {
  static const _settings = [
    (name: 'Large', scale: 1.0, rtl: false, traits: GlassTraitsOverrideData()),
    (
      name: 'AX3',
      scale: 40 / 17,
      rtl: false,
      traits: GlassTraitsOverrideData(),
    ),
    (
      name: 'Bold Text',
      scale: 1.0,
      rtl: false,
      traits: GlassTraitsOverrideData(boldText: true),
    ),
    (
      name: 'Dark',
      scale: 1.0,
      rtl: false,
      traits: GlassTraitsOverrideData(brightness: Brightness.dark),
    ),
    (
      name: 'Reduce Transparency',
      scale: 1.0,
      rtl: false,
      traits: GlassTraitsOverrideData(reduceTransparency: true),
    ),
    (
      name: 'Right to left',
      scale: 1.0,
      rtl: true,
      traits: GlassTraitsOverrideData(),
    ),
  ];

  var _at = 0;

  @override
  Widget build(BuildContext context) {
    final setting = _settings[_at];
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(setting.scale)),
      child: Directionality(
        textDirection: setting.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: GlassTraitsOverride(
          data: setting.traits,
          child: BasilPage(
            setting: setting.name,
            onNext: () => setState(() => _at = (_at + 1) % _settings.length),
          ),
        ),
      ),
    );
  }
}

class const BasilPage({
  required final String setting,
  required final VoidCallback onNext,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Basil')),
    toolbar: GlassToolbar(
      items: [
        const GlassBarSpacer.flexible(),
        GlassBarButton(label: Text(setting), onPressed: onNext),
        const GlassBarSpacer.flexible(),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Today'),
            children: [
              GlassListRow(
                leading: const Icon(CupertinoIcons.drop),
                title: const Text('Water at noon'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: true,
                      semanticLabel: 'Water at noon',
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
              const GlassListRow(
                leading: Icon(CupertinoIcons.sun_max),
                title: Text('Light'),
                detail: Text('6 h'),
              ),
              const GlassListRow(
                leading: Icon(CupertinoIcons.thermometer),
                title: Text('Soil'),
                subtitle: Text('A little dry'),
              ),
            ],
          ),
          Center(
            child: GlassButton.prominent(
              onPressed: () {},
              child: const Text('Water now'),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: SettingsTour(), frame: DemoFrame.phone);
