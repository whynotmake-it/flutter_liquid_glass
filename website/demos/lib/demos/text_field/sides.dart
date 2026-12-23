import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NightlyRate({super.key}) extends StatefulWidget {
  @override
  State<NightlyRate> createState() => _NightlyRateState();
}

class _NightlyRateState() extends State<NightlyRate> {
  final _rate = TextEditingController(text: '140');

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTextField(
    controller: _rate,
    labelText: 'Price',
    helperText: 'Guests see it with the cleaning fee added.',
    prefix: const _Side(EdgeInsetsDirectional.only(start: 12), 'EUR'),
    suffix: const _Side(EdgeInsetsDirectional.only(end: 12), 'per night'),
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    maxLength: 4,
    style: GlassTextField.styleFrom(
      borderStyle: GlassTextFieldBorderStyle.roundedRect,
    ),
  );
  // #enddocregion look
}

class const _Side(final EdgeInsetsGeometry padding, final String text)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: GlassDefaultTextStyle(
      role: GlassTextRole.body,
      style: const TextStyle(color: GlassColors.secondaryLabel),
      child: Text(text),
    ),
  );
}
// #enddocregion

const demo = Demo(child: NightlyRate(), height: 280, zoom: 2.1);
