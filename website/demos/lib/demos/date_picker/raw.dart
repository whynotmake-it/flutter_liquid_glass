import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FareCalendar({super.key}) extends StatefulWidget {
  @override
  State<FareCalendar> createState() => _FareCalendarState();
}

class _FareCalendarState() extends State<FareCalendar> {
  static const _white = Color(0xFFFFFFFF);
  static const _cheap = Color(0xFFB8FF9E);

  var _day = DateTime(2026, 5, 21);

  static int _fareOn(DateTime day) => 48 + (day.day * 37 + day.month * 11) % 90;

  // #docregion look
  @override
  Widget build(BuildContext context) => RawGlassDatePicker(
    value: _day,
    onChanged: (day) => setState(() => _day = day),
    dayBuilder: _fare,
    titleBuilder: (context, title) => GlassDatePickerTitleLabel(
      details: title,
      color: _white,
      accentColor: _cheap,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    ),
    arrowBuilder: (context, arrow) => Icon(
      arrow.pointsRight
          ? CupertinoIcons.arrow_right_circle_fill
          : CupertinoIcons.arrow_left_circle_fill,
      color: _white.withValues(alpha: arrow.enabled ? 1 : 0.4),
      size: 28,
    ),
    weekdayBuilder: (context, weekday) => Text(
      weekday.label[0],
      textAlign: TextAlign.center,
      style: const TextStyle(color: _white, fontSize: 13),
    ),
    monthYearBuilder: (context, months) => GlassMonthYearPicker(
      value: months.month,
      onChanged: months.onChanged,
      style: const GlassDatePickerStyle(
        wheels: GlassPickerStyle(textStyle: TextStyle(color: _white)),
      ),
    ),
  );
  // #enddocregion look

  static Widget _fare(BuildContext context, GlassDatePickerDayDetails day) {
    final fare = _fareOn(day.date);
    final ink = day.selected
        ? const Color(0xFF0B3B5C)
        : fare < 65
        ? _cheap
        : _white;
    return SizedBox.fromSize(
      size: day.size,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: day.selected ? _white : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.date.day}',
                style: TextStyle(
                  color: ink,
                  fontSize: 17,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '\$$fare',
                style: TextStyle(color: ink, fontSize: 11, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// #enddocregion

const demo = Demo(
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Color(0xE60B3550),
        borderRadius: BorderRadius.all(Radius.circular(32)),
      ),
      child: Padding(padding: EdgeInsets.all(8), child: FareCalendar()),
    ),
  ),
  backdrop: Backdrop.coast,
  height: 500,
  zoom: 1.35,
  padding: EdgeInsets.all(8),
);
