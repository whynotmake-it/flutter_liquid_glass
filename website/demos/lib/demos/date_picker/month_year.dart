import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CardExpiry({super.key}) extends StatefulWidget {
  @override
  State<CardExpiry> createState() => _CardExpiryState();
}

class _CardExpiryState() extends State<CardExpiry> {
  var _expires = DateTime(2026, 6);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassMonthYearPicker(
    value: _expires,
    onChanged: (month) => setState(() => _expires = month),
    minimumDate: DateTime(2026, 6),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: CardExpiry(),
  height: 380,
  zoom: 1.5,
  padding: EdgeInsets.zero,
);
