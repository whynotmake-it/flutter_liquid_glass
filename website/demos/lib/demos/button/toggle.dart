import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Formatting({super.key}) extends StatefulWidget {
  @override
  State<Formatting> createState() => _FormattingState();
}

class _FormattingState() extends State<Formatting> {
  var _bold = true;
  var _italic = false;

  // #docregion look
  Widget _toggle(
    IconData icon,
    String label, {
    required bool isOn,
    required ValueChanged<bool> onChanged,
  }) => GlassButton(
    isSelected: isOn,
    onPressed: () => onChanged(!isOn),
    semanticLabel: label,
    child: Icon(icon),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 18,
    children: [
      GlassDefaultTextStyle(
        role: GlassTextRole.title3,
        style: TextStyle(
          fontWeight: _bold ? FontWeight.w700 : FontWeight.w400,
          fontStyle: _italic ? FontStyle.italic : FontStyle.normal,
        ),
        child: const Text('Basil wants six hours of sun'),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          _toggle(
            CupertinoIcons.bold,
            'Bold',
            isOn: _bold,
            onChanged: (on) => setState(() => _bold = on),
          ),
          _toggle(
            CupertinoIcons.italic,
            'Italic',
            isOn: _italic,
            onChanged: (on) => setState(() => _italic = on),
          ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: Formatting(), height: 280, zoom: 2);
