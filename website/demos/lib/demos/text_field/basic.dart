import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripName({super.key}) extends StatefulWidget {
  @override
  State<TripName> createState() => _TripNameState();
}

class _TripNameState() extends State<TripName> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTextField(
    controller: _name,
    placeholder: 'Name your trip',
    clearButtonMode: GlassClearButtonMode.whileEditing,
    style: GlassTextField.styleFrom(
      borderStyle: GlassTextFieldBorderStyle.roundedRect,
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: TripName(),
  backdrop: Backdrop.dunes,
  height: 420,
  zoom: 2.6,
  padding: EdgeInsets.fromLTRB(24, 84, 24, 0),
);
