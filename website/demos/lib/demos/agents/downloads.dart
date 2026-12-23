import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DownloadsPage({super.key}) extends StatefulWidget {
  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState() extends State<DownloadsPage> {
  var _onlyOnWifi = true;
  var _keep = 5;
  var _megabytes = 840;

  Future<void> _clear() async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Delete all downloads?'),
      message: Text('This frees $_megabytes MB. Episodes stay in your list.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Delete')),
      ],
    );
    if (!mounted || !(chosen?.isDestructive ?? false)) return;
    setState(() => _megabytes = 0);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Downloads')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            footer: const Text('Older episodes are deleted by themselves.'),
            children: [
              GlassListRow(
                title: const Text('Only on Wi-Fi'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _onlyOnWifi,
                      onChanged: (on) => setState(() => _onlyOnWifi = on),
                    ),
                  ),
                ],
              ),
              GlassListRow(
                title: Text('Keep $_keep episodes'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassStepper(
                      value: _keep.toDouble(),
                      min: 1,
                      max: 20,
                      semanticLabel: 'Episodes to keep',
                      onChanged: (value) =>
                          setState(() => _keep = value.round()),
                    ),
                  ),
                ],
              ),
            ],
          ),
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Used'),
                detail: Text('$_megabytes MB'),
              ),
              if (_megabytes > 0)
                GlassListRow(
                  title: Text(
                    'Delete all downloads',
                    style: TextStyle(
                      color: GlassDynamicColor.resolve(
                        GlassColors.systemRed,
                        context,
                      ),
                    ),
                  ),
                  onPressed: _clear,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: DownloadsPage(),
  frame: DemoFrame.phone,
  height: 560,
);
