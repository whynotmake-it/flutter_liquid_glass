import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
const oldTheme = CupertinoThemeData(
  textTheme: CupertinoTextThemeData(
    textStyle: TextStyle(
      color: CupertinoColors.label,
      fontFamily: 'Inter',
      fontSize: 17,
    ),
    navTitleTextStyle: TextStyle(
      color: CupertinoColors.label,
      fontFamily: 'Inter',
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
  ),
);

class const OldApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CupertinoApp(
    debugShowCheckedModeBanner: false,
    // #docregion look
    builder: (context, child) => GlassScope(child: GlassToaster(child: child!)),
    // #enddocregion look
    theme: oldTheme,
    home: const OldSettingsPage(),
  );
}

class const OldSettingsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground,
    navigationBar: const CupertinoNavigationBar(middle: Text('Settings')),
    child: SafeArea(
      child: CupertinoListSection.insetGrouped(
        children: [
          const CupertinoListTile(title: Text('Profile')),
          const CupertinoListTile(title: Text('Notifications')),
          CupertinoListTile(
            title: const Text('Playback'),
            trailing: const CupertinoListTileChevron(),
            // #docregion look
            onTap: () => Navigator.push(
              context,
              GlassPageRoute<void>(
                builder: (context) => const NewPlaybackPage(),
              ),
            ),
            // #enddocregion look
          ),
        ],
      ),
    ),
  );
}

class const NewPlaybackPage({super.key}) extends StatefulWidget {
  @override
  State<NewPlaybackPage> createState() => _NewPlaybackPageState();
}

class _NewPlaybackPageState() extends State<NewPlaybackPage> {
  var _gapless = false;
  final _volume = ValueNotifier(0.4);

  @override
  void dispose() {
    _volume.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    // #docregion look
    navigationBar: GlassNavigationBar(
      leading: [
        GlassBarButton(
          icon: const GlassBackChevron(),
          semanticLabel: GlassLocalizations.of(context).backButtonLabel,
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
      title: const Text('Playback'),
    ),
    // #enddocregion look
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Gapless'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _gapless,
                      onChanged: (on) => setState(() => _gapless = on),
                    ),
                  ),
                ],
              ),
            ],
          ),
          GlassListSection(
            header: const Text('Volume limit'),
            children: [
              GlassListRow(
                child: ValueListenableBuilder(
                  valueListenable: _volume,
                  builder: (context, volume, _) => GlassSlider(
                    value: volume,
                    onChanged: (volume) => _volume.value = volume,
                    semanticLabel: 'Volume limit',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: OldApp(), frame: DemoFrame.phone, height: 460);
