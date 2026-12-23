import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/moon_day.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SowingCalendar({super.key}) extends StatefulWidget {
  @override
  State<SowingCalendar> createState() => _SowingCalendarState();
}

class _SowingCalendarState() extends State<SowingCalendar> {
  static const _moss = Color(0xFF2F9E5B);

  var _day = DateTime(2026, 6, 18);

  // #docregion advice
  (String, String) get _advice => switch (MoonDay.phaseOf(_day)) {
    < 0.03 || > 0.97 => ('New moon', 'Rest the beds'),
    < 0.22 => ('Waxing crescent', 'Sow lettuce and spinach'),
    < 0.28 => ('First quarter', 'Sow beans and tomatoes'),
    < 0.47 => ('Waxing gibbous', 'Plant out seedlings'),
    < 0.53 => ('Full moon', 'Harvest and water'),
    < 0.72 => ('Waning gibbous', 'Sow carrots and beets'),
    < 0.78 => ('Last quarter', 'Turn the compost'),
    _ => ('Waning crescent', 'Prune and weed'),
  };
  // #enddocregion advice

  @override
  Widget build(BuildContext context) {
    final (phase, work) = _advice;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 28,
        children: [
          GlassSurface(
            shape: const LiquidRoundedSuperellipse(radius: 30),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: 320,
                // #docregion look
                child: GlassDatePicker(
                  value: _day,
                  onChanged: (day) => setState(() => _day = day),
                  style: GlassDatePickerStyle(
                    accentColor: _moss,
                    dayBuilder: (context, day) => SizedBox.fromSize(
                      size: day.size,
                      child: MoonDay(day: day, accent: _moss),
                    ),
                  ),
                ),
                // #enddocregion look
              ),
            ),
          ),
          SizedBox(
            width: 190,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                PhotoText(
                  phase,
                  size: 28,
                  align: TextAlign.start,
                  weight: FontWeight.w700,
                ),
                PhotoText(work, size: 17, align: TextAlign.start),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// #enddocregion

const demo = Demo(
  child: SowingCalendar(),
  backdrop: Backdrop.aurora,
  brightness: Brightness.dark,
  height: 510,
  zoom: 1.3,
  padding: EdgeInsets.all(16),
);
