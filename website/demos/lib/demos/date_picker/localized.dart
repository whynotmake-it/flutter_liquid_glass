import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion look
class const DutchGlass() extends DefaultGlassLocalizations {
  static const _months = [
    ...['januari', 'februari', 'maart', 'april', 'mei', 'juni'],
    ...['juli', 'augustus', 'september', 'oktober', 'november', 'december'],
  ];
  static const _days = ['MA', 'DI', 'WO', 'DO', 'VR', 'ZA', 'ZO'];

  @override
  int get firstDayOfWeek => DateTime.monday;

  @override
  String monthName(int month) => _months[month - 1];

  @override
  String weekdayAbbreviation(int weekday) => _days[weekday - 1];

  @override
  String weekdayNarrow(int weekday) => _days[weekday - 1][0];

  @override
  String compactDate(DateTime date) =>
      '${date.day} ${monthName(date.month).substring(0, 3)} ${date.year}';
}
// #enddocregion look

class const DutchGlassDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'nl';

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture(const DutchGlass());

  @override
  bool shouldReload(DutchGlassDelegate old) => false;
}

class const TulipWeek({super.key}) extends StatefulWidget {
  @override
  State<TulipWeek> createState() => _TulipWeekState();
}

class _TulipWeekState() extends State<TulipWeek> {
  var _day = DateTime(2026, 3, 12);

  @override
  Widget build(BuildContext context) => Localizations.override(
    context: context,
    locale: const Locale('nl'),
    delegates: const [DutchGlassDelegate()],
    child: GlassDatePicker(
      value: _day,
      onChanged: (day) => setState(() => _day = day),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: TulipWeek()),
  height: 480,
  zoom: 1.35,
  padding: EdgeInsets.all(8),
);
