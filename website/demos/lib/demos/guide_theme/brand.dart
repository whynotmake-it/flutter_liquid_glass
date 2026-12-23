import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion theme
const _beet = GlassDynamicColor.withBrightness(
  color: Color(0xFFB4235A),
  darkColor: Color(0xFFFF6FA0),
);
const _leaf = GlassDynamicColor.withBrightness(
  color: Color(0xFF3F7D3A),
  darkColor: Color(0xFF8CCB6E),
);

final harvest = GlassThemeData(
  primaryColor: _beet,
  colorScheme: const GlassColorScheme(
    label: GlassDynamicColor.withBrightness(
      color: Color(0xFF3B1A28),
      darkColor: Color(0xFFFFEDE0),
    ),
  ),
  textTheme: const GlassTextTheme(
    headline: TextStyle(fontWeight: FontWeight.w800),
  ),
  styles: [
    GlassSwitch.styleFrom(activeTrackColor: _leaf),
    GlassSlider.styleFrom(activeTrackColor: _leaf),
    GlassButton.styleFrom(shape: const LiquidRoundedSuperellipse(radius: 14)),
    GlassListSection.styleFrom(
      backgroundColor: const GlassDynamicColor.withBrightness(
        color: Color(0xFFFFFBF2),
        darkColor: Color(0xFF38202A),
      ),
      iconColor: _leaf,
      titleTextStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
    const GlassNavigationBarStyle(
      largeTitleTextStyle: TextStyle(
        fontWeight: FontWeight.w900,
        letterSpacing: -1.5,
      ),
    ),
  ],
);
// #enddocregion theme

final ios = GlassThemeData(
  primaryColor: GlassColors.systemBlue,
  colorScheme: const GlassColorScheme(label: GlassColors.label),
  textTheme: const GlassTextTheme(
    headline: TextStyle(fontWeight: FontWeight.w600),
  ),
  styles: [
    GlassSwitch.styleFrom(activeTrackColor: GlassColors.systemGreen),
    GlassSlider.styleFrom(activeTrackColor: GlassColors.systemBlue),
    GlassButton.styleFrom(shape: const LiquidRoundedSuperellipse(radius: 25)),
    GlassListSection.styleFrom(
      backgroundColor: GlassColors.secondarySystemGroupedBackground,
      iconColor: GlassColors.systemBlue,
      titleTextStyle: const TextStyle(fontWeight: FontWeight.w400),
    ),
    const GlassNavigationBarStyle(
      largeTitleTextStyle: TextStyle(
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    ),
  ],
);

class const FarmApp({super.key}) extends StatefulWidget {
  @override
  State<FarmApp> createState() => _FarmAppState();
}

class _FarmAppState() extends State<FarmApp> {
  var _branded = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassScope(
    theme: _branded ? harvest : ios,
    child: BoxPage(onBrand: () => setState(() => _branded = !_branded)),
  );
  // #enddocregion look
}
// #enddocregion

class const BoxPage({required final VoidCallback onBrand, super.key})
    extends StatefulWidget {
  @override
  State<BoxPage> createState() => _BoxPageState();
}

class _BoxPageState() extends State<BoxPage> {
  var _weekly = true;
  var _fruit = 0.6;
  var _size = 1;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Your box'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.paintbrush),
          semanticLabel: 'Change the theme',
          onPressed: widget.onBrand,
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(26),
              child: SizedBox(
                height: 150,
                child: Image(image: Photo.bloom.image, fit: BoxFit.cover),
              ),
            ),
          ),
          GlassListSection(
            header: const Text('Thursday'),
            children: [
              GlassListRow(
                leading: const Icon(CupertinoIcons.house_fill),
                title: const Text('Leave at the door'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _weekly,
                      onChanged: (weekly) => setState(() => _weekly = weekly),
                      semanticLabel: 'Leave at the door',
                    ),
                  ),
                ],
              ),
              GlassListRow(
                leading: const Icon(CupertinoIcons.tree),
                title: const Text('Greens'),
                detail: const Text('3 bunches'),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () {},
              ),
              GlassListRow(
                leading: const Icon(CupertinoIcons.sun_max_fill),
                title: const Text('Fruit'),
                accessories: [
                  GlassListAccessory.custom(
                    SizedBox(
                      width: 170,
                      child: GlassSlider(
                        value: _fruit,
                        onChanged: (fruit) => setState(() => _fruit = fruit),
                        semanticLabel: 'Fruit',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
            child: GlassSegmentedControl<int>(
              groupValue: _size,
              onChanged: (size) => setState(() => _size = size),
              segments: const [
                GlassSegment(value: 0, label: Text('Small')),
                GlassSegment(value: 1, label: Text('Family')),
                GlassSegment(value: 2, label: Text('Feast')),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: GlassButton.prominent(
                onPressed: () {},
                child: const Text('Order for 24.50'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

const demo = Demo(child: FarmApp(), frame: DemoFrame.phone);
