import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_deck.dart';
import 'package:glass_docs_demos/demos/raw/_ink.dart';
import 'package:glass_docs_demos/demos/raw/_transit.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
/// One room heater, three products. The state is shared; every control under
/// it is a raw one in the clothes of its brand.
class const Heater({super.key}) extends StatefulWidget {
  @override
  State<Heater> createState() => _HeaterState();
}

class _HeaterState() extends State<Heater> {
  static const _modes = ['Heat', 'Cool', 'Fan'];

  var _mode = 0;
  var _degrees = 21.0;
  var _night = false;
  var _hours = 2;

  void _setMode(int mode) => setState(() => _mode = mode);
  void _setDegrees(double degrees) => setState(() => _degrees = degrees);
  void _setNight(bool night) => setState(() => _night = night);
  void _setHours(int hours) => setState(() => _hours = hours);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ColoredBox(
          color: Transit.black,
          child: _Panel(
            reading: Text(
              '${_degrees.round()}',
              style: Transit.type(172),
            ),
            mode: TransitSelector(
              items: _modes,
              selected: _mode,
              onChanged: _setMode,
              semanticLabel: 'Mode',
            ),
            degrees: TransitSlider(
              value: _degrees,
              min: 16,
              max: 26,
              onChanged: _setDegrees,
              semanticLabel: 'Temperature',
            ),
            nightLabel: Text('NIGHT', style: Transit.type(20)),
            night: TransitSwitch(
              value: _night,
              onChanged: _setNight,
              semanticLabel: 'Night',
            ),
            hoursLabel: Text('$_hours H', style: Transit.type(34)),
            hours: TransitStepper(
              value: _hours,
              onChanged: _setHours,
              semanticLabel: 'Hours',
            ),
          ),
        ),
      ),
      Expanded(
        child: DottedPaper(
          child: _Panel(
            reading: Handwriting('${_degrees.round()}', size: 124),
            mode: RingSelector(
              items: _modes,
              selected: _mode,
              onChanged: _setMode,
              semanticLabel: 'Mode',
            ),
            degrees: PencilSlider(
              value: _degrees,
              min: 16,
              max: 26,
              onChanged: _setDegrees,
              semanticLabel: 'Temperature',
            ),
            nightLabel: const Handwriting('night', size: 22),
            night: ScribbleSwitch(
              value: _night,
              onChanged: _setNight,
              semanticLabel: 'Night',
            ),
            hoursLabel: const Handwriting('hours', size: 22),
            hours: TallyStepper(
              value: _hours,
              min: 1,
              max: 9,
              onChanged: _setHours,
              semanticLabel: 'Hours',
            ),
          ),
        ),
      ),
      Expanded(
        child: DeckCase(
          child: _Panel(
            reading: LampDigits('${_degrees.round()}', height: 112),
            mode: DeckKeys(
              keys: [for (final mode in _modes) (label: mode, icon: null)],
              selected: _mode,
              onChanged: _setMode,
              semanticLabel: 'Mode',
            ),
            degrees: Fader(
              value: _degrees,
              min: 16,
              max: 26,
              onChanged: _setDegrees,
              semanticLabel: 'Temperature',
            ),
            nightLabel: Text('NIGHT', style: Deck.print(13)),
            night: Padding(
              padding: const EdgeInsets.only(right: 22),
              child: ToggleLever(
                value: _night,
                onChanged: _setNight,
                semanticLabel: 'Night',
              ),
            ),
            hoursLabel: LampDigits(
              '$_hours',
              height: 30,
              semanticLabel: '$_hours hours',
            ),
            hours: CapStepper(
              value: _hours,
              min: 1,
              onChanged: _setHours,
              semanticLabel: 'Hours',
            ),
          ),
        ),
      ),
    ],
  );
}

class const _Panel({
  required final Widget reading,
  required final Widget mode,
  required final Widget degrees,
  required final Widget nightLabel,
  required final Widget night,
  required final Widget hoursLabel,
  required final Widget hours,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: reading,
          ),
        ),
        SizedBox(height: 76, child: Center(child: degrees)),
        const SizedBox(height: 14),
        SizedBox(height: 76, child: Center(child: mode)),
        const SizedBox(height: 14),
        for (final (label, control) in [
          (nightLabel, night),
          (hoursLabel, hours),
        ])
          SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [label, control],
            ),
          ),
      ],
    ),
  );
}
// #enddocregion

class const _Scaled() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const FittedBox(
    child: SizedBox(width: 960, height: 560, child: Heater()),
  );
}

const demo = Demo(
  child: _Scaled(),
  frame: DemoFrame.bare,
  width: 960,
  height: 560,
  brightness: Brightness.light,
);
