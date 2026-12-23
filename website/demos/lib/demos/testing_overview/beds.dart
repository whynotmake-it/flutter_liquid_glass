import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BedsPage({super.key}) extends StatefulWidget {
  @override
  State<BedsPage> createState() => _BedsPageState();
}

class _BedsPageState() extends State<BedsPage> {
  final _watered = {'Tomatoes': true, 'Basil': false, 'Mint': true};

  Future<void> _add() async {
    final name = await showGlassSheet<String>(
      context: context,
      detents: const [GlassSheetDetent.medium],
      semanticLabel: 'New bed',
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Align(
          alignment: Alignment.topCenter,
          child: GlassTextField(
            placeholder: 'Name the bed',
            onSubmitted: (name) => Navigator.pop(context, name),
          ),
        ),
      ),
    );
    if (name != null && mounted) setState(() => _watered[name] = false);
  }

  Future<bool> _confirmRemoval(String bed) async {
    final choice = await showGlassAlert(
      context: context,
      title: Text('Remove $bed?'),
      message: const Text('Its watering schedule goes with it.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Remove')),
      ],
    );
    return choice?.isDestructive ?? false;
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Beds'),
      trailing: [
        GlassBarButton(
          key: const ValueKey('add'),
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'New bed',
          onPressed: _add,
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Watered today'),
            ids: _watered.keys.toList(),
            children: [for (final bed in _watered.keys) _bed(bed)],
          ),
          const LitresSection(),
        ],
      ),
    ),
  );

  Widget _bed(String bed) => GlassSwipeActions(
    trailing: [
      GlassSwipeAction(
        title: 'Remove',
        destructive: true,
        confirm: () => _confirmRemoval(bed),
        onPressed: () => setState(() => _watered.remove(bed)),
      ),
    ],
    child: GlassListRow(
      title: Text(bed),
      accessories: [
        GlassListAccessory.custom(
          GlassSwitch(
            value: _watered[bed]!,
            semanticLabel: 'Water $bed',
            onChanged: (on) => setState(() => _watered[bed] = on),
          ),
        ),
      ],
    ),
  );
}

class const LitresSection({super.key}) extends StatefulWidget {
  @override
  State<LitresSection> createState() => _LitresSectionState();
}

class _LitresSectionState() extends State<LitresSection> {
  var _litres = 4.0;

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: Text('${_litres.round()} litres a bed'),
    children: [
      GlassListRow(
        title: GlassSlider(
          value: _litres,
          max: 10,
          semanticLabel: 'Litres a bed',
          onChanged: (litres) => setState(() => _litres = litres),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: BedsPage(), frame: DemoFrame.phone);
