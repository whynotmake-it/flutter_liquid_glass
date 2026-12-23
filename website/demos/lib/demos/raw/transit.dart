import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_transit.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NightLine({super.key}) extends StatefulWidget {
  @override
  State<NightLine> createState() => _NightLineState();
}

class _NightLineState() extends State<NightLine> {
  static const _stops = [
    'Harbour',
    'Fish market',
    'Old town',
    'Museum',
    'Stadium',
    'Lakeside',
    'Airport',
  ];
  static const _departures = [
    ('23:40', 'Stand 2'),
    ('23:52', 'Stand 2'),
    ('00:04', 'Stand 5'),
    ('00:16', 'Stand 2'),
    ('00:44', 'Stand 1'),
  ];

  var _departure = 1;
  var _stop = 3;
  var _riders = 2;
  var _stepFree = false;
  var _ticket = 0;

  int get _cents => (180 + 45 * _stop) * _riders * const [1, 2, 3][_ticket];

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Transit.black,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: Transit.yellow,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 34, 18, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('NIGHT\nLINE', style: Transit.type(66, Transit.black)),
                const Spacer(),
                ColoredBox(
                  color: Transit.black,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text('N7', style: Transit.type(52)),
                  ),
                ),
              ],
            ),
          ),
        ),
        LampSign('${_stops[_stop]} ${_departures[_departure].$1}'),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RollBlind(
                  rows: _departures,
                  value: _departure,
                  semanticLabel: 'Departure',
                  onChanged: (row) => setState(() => _departure = row),
                ),
                LineMap(
                  stops: _stops,
                  stop: _stop,
                  semanticLabel: 'Where to',
                  onChanged: (stop) => setState(() => _stop = stop),
                ),
                Row(
                  children: [
                    Text('$_riders', style: Transit.type(58, Transit.white)),
                    const SizedBox(width: 10),
                    TransitStepper(
                      value: _riders,
                      semanticLabel: 'Riders',
                      onChanged: (riders) => setState(() => _riders = riders),
                    ),
                    const Spacer(),
                    Text('STEP\nFREE', style: Transit.type(17)),
                    const SizedBox(width: 10),
                    TransitSwitch(
                      value: _stepFree,
                      semanticLabel: 'Step-free',
                      onChanged: (on) => setState(() => _stepFree = on),
                    ),
                  ],
                ),
                TransitSelector(
                  items: const ['Single', 'Return', 'All night'],
                  selected: _ticket,
                  semanticLabel: 'Ticket',
                  onChanged: (ticket) => setState(() => _ticket = ticket),
                ),
                TransitButton(
                  label: 'Pay ${(_cents / 100).toStringAsFixed(2)}',
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: NightLine(),
  frame: DemoFrame.phone,
  brightness: Brightness.dark,
);
