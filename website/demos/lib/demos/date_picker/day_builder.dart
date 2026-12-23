import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RunLog({super.key}) extends StatefulWidget {
  @override
  State<RunLog> createState() => _RunLogState();
}

class _RunLogState() extends State<RunLog> {
  static const _easy = Color(0xFF34C759);
  static const _long = Color(0xFFFF9500);
  static const _digits = TextStyle(fontSize: 20, height: 1.2);

  static final _runs = {
    for (final day in [2, 5, 9, 12, 16, 19, 23]) DateTime(2026, 9, day): _easy,
    for (final day in [6, 13, 20]) DateTime(2026, 9, day): _long,
  };

  var _day = DateTime(2026, 9, 12);

  // #docregion look
  static Widget _cell(BuildContext context, GlassDatePickerDayDetails day) {
    final colors = GlassTheme.colorsOf(context);
    final run = _runs[day.date];
    return Stack(
      alignment: Alignment.center,
      children: [
        GlassDatePickerDayCell(
          details: day,
          color: colors.label,
          accentColor: _easy,
          selectedColor: GlassTheme.contentColorOf(context)(colors.label),
          onAccentColor: const Color(0xFFFFFFFF),
          unavailableColor: colors.quaternaryLabel,
          todayFillColor: _easy.withValues(alpha: 0.12),
          style: _digits,
          selectedStyle: _digits.copyWith(fontWeight: FontWeight.w600),
          scale: GlassTextScale.fixed(context),
        ),
        if (run != null)
          Positioned(
            bottom: 5,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: run, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => GlassDatePicker(
    value: _day,
    onChanged: (day) => setState(() => _day = day),
    style: const GlassDatePickerStyle(dayBuilder: _cell),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: RunLog()),
  height: 480,
  zoom: 1.35,
  padding: EdgeInsets.all(8),
);
