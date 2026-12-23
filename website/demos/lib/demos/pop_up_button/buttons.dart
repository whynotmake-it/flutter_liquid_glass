import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Speeds({super.key}) extends StatefulWidget {
  @override
  State<Speeds> createState() => _SpeedsState();
}

class _SpeedsState() extends State<Speeds> {
  var _speed = 1.0;

  Widget _popUp(GlassPopUpButtonBuilder? builder) => GlassPopUpButton<double>(
    value: _speed,
    onChanged: (speed) => setState(() => _speed = speed),
    semanticLabel: 'Speed',
    menuChildren: const [
      GlassPopUpItem(value: 0.5, title: 'Half speed'),
      GlassPopUpItem(value: 1, title: 'Normal'),
      GlassPopUpItem(value: 2, title: 'Double speed'),
    ],
    builder: builder,
  );

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 16,
    runSpacing: 16,
    children: [
      _popUp(null),
      // #docregion look
      _popUp(
        (context, details) => GlassButton.gray(
          onPressed: details.onPressed,
          statesController: details.statesController,
          focusNode: details.focusNode,
          child: details.label,
        ),
      ),
      // #enddocregion look
      _popUp(
        (context, details) => GlassButton.tinted(
          onPressed: details.onPressed,
          statesController: details.statesController,
          focusNode: details.focusNode,
          child: details.label,
        ),
      ),
      _popUp(
        (context, details) => GlassButton.plain(
          onPressed: details.onPressed,
          statesController: details.statesController,
          focusNode: details.focusNode,
          child: details.label,
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: Speeds(), height: 200, zoom: 1.4);
