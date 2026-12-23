import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion strings
class const DutchGlassLocalizations() extends DefaultGlassLocalizations {
  static final _months =
      'januari februari maart april mei juni juli '
              'augustus september oktober november december'
          .split(' ');
  static final _days =
      'maandag dinsdag woensdag donderdag vrijdag zaterdag zondag'.split(' ');

  @override
  int get firstDayOfWeek => DateTime.monday;

  @override
  String monthName(int month) => _months[month - 1];

  @override
  String weekdayAbbreviation(int weekday) =>
      _days[weekday - 1].substring(0, 2).toUpperCase();

  @override
  String dayLabel(DateTime date, {required bool today}) =>
      '${_days[date.weekday - 1]} ${date.day} ${monthName(date.month)}'
      '${today ? ', vandaag' : ''}';

  @override
  String get previousMonthLabel => 'Vorige maand';

  @override
  String get nextMonthLabel => 'Volgende maand';
}
// #enddocregion strings

// #docregion delegate
class const DutchGlassDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'nl';

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture(const DutchGlassLocalizations());

  @override
  bool shouldReload(DutchGlassDelegate old) => false;
}
// #enddocregion delegate

class const DepartureDay({super.key}) extends StatefulWidget {
  @override
  State<DepartureDay> createState() => _DepartureDayState();
}

class _DepartureDayState() extends State<DepartureDay> {
  var _locale = const Locale('en');
  var _day = DateTime(2026, 10, 14);

  @override
  Widget build(BuildContext context) => GlassSurface(
    shape: const LiquidRoundedSuperellipse(radius: 30),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          GlassSegmentedControl<Locale>(
            groupValue: _locale,
            onChanged: (locale) => setState(() => _locale = locale),
            segments: const [
              GlassSegment(value: Locale('en'), label: Text('English')),
              GlassSegment(value: Locale('nl'), label: Text('Nederlands')),
            ],
          ),
          Localizations.override(
            context: context,
            locale: _locale,
            delegates: const [
              DefaultGlassLocalizations.delegate,
              DutchGlassDelegate(),
            ],
            child: GlassDatePicker(
              value: _day,
              today: DateTime(2026, 10, 9),
              onChanged: (day) => setState(() => _day = day),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 350, child: DepartureDay()),
  backdrop: Backdrop.dunes,
  height: 560,
  zoom: 1.2,
  narrowest: 400,
);
