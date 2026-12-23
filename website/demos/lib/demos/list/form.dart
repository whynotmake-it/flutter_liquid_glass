import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BeanForm({super.key}) extends StatefulWidget {
  @override
  State<BeanForm> createState() => _BeanFormState();
}

class _BeanFormState() extends State<BeanForm> {
  final _name = TextEditingController(text: 'Yirgacheffe');
  final _roaster = TextEditingController();
  var _grams = 18.0;

  @override
  void dispose() {
    _name.dispose();
    _roaster.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('New beans'),
    footer: const Text('You can weigh a dose later.'),
    children: [
      // #docregion look
      GlassTextFieldRow(
        field: GlassTextField(controller: _name, placeholder: 'Name'),
      ),
      GlassTextFieldRow(
        leading: const Icon(CupertinoIcons.house),
        field: GlassTextField(controller: _roaster, placeholder: 'Roaster'),
      ),
      // #enddocregion look
      GlassListRow(
        title: Text('Dose, ${_grams.round()} g'),
        accessories: [
          GlassListAccessory.custom(
            GlassStepper(
              value: _grams,
              semanticLabel: 'Dose',
              onChanged: (grams) => setState(() => _grams = grams),
            ),
          ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: BeanForm()),
  height: 340,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
