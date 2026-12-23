import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BeforeAndAfter({super.key}) extends StatefulWidget {
  @override
  State<BeforeAndAfter> createState() => _BeforeAndAfterState();
}

class _BeforeAndAfterState() extends State<BeforeAndAfter> {
  var _on = false;
  var _volume = 0.3;
  var _view = 'List';

  void _toggle(bool on) => setState(() => _on = on);
  void _turn(double volume) => setState(() => _volume = volume);
  void _show(String? view) => setState(() => _view = view ?? _view);

  @override
  Widget build(BuildContext context) => Row(
    spacing: 28,
    children: [
      Expanded(
        child: _Controls([
          CupertinoSwitch(value: _on, onChanged: _toggle),
          CupertinoSlider(value: _volume, onChanged: _turn),
          CupertinoSlidingSegmentedControl(
            groupValue: _view,
            onValueChanged: _show,
            children: const {'List': Text('List'), 'Map': Text('Map')},
          ),
          CupertinoButton.filled(
            onPressed: () => _toggle(!_on),
            child: const Text('Save'),
          ),
        ]),
      ),
      Expanded(
        child: _Controls([
          GlassSwitch(value: _on, onChanged: _toggle),
          GlassSlider(value: _volume, onChanged: _turn),
          GlassSegmentedControl(
            groupValue: _view,
            onChanged: _show,
            segments: const [
              GlassSegment(value: 'List', label: Text('List')),
              GlassSegment(value: 'Map', label: Text('Map')),
            ],
          ),
          GlassButton.prominent(
            onPressed: () => _toggle(!_on),
            child: const Text('Save'),
          ),
        ]),
      ),
    ],
  );
}
// #enddocregion

class const _Controls(final List<Widget> children) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 10,
    children: [
      for (final child in children)
        SizedBox(height: 54, child: Center(child: child)),
    ],
  );
}

const demo = Demo(
  child: CupertinoTheme(
    data: CupertinoThemeData(
      textTheme: CupertinoTextThemeData(
        textStyle: _text,
        actionTextStyle: _text,
      ),
    ),
    child: BeforeAndAfter(),
  ),
  height: 470,
  zoom: 1.5,
);

const _text = TextStyle(fontFamily: 'Inter', fontSize: 17);
