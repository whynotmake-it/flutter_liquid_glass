import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_ink.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Planner({super.key}) extends StatefulWidget {
  @override
  State<Planner> createState() => _PlannerState();
}

class _PlannerState() extends State<Planner> {
  static final _today = DateTime(2026, 12, 9);

  var _day = DateTime(2026, 12, 11);
  final _tasks = [
    'Call the framer',
    'Repot the ficus',
    'Dentist at 4',
    'Post card to Ida',
  ];
  final _done = {'Repot the ficus'};
  var _water = 3;
  var _energy = 0.42;

  @override
  Widget build(BuildContext context) => DottedPaper(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: PaperCalendar(
              value: _day,
              today: _today,
              onChanged: (day) => setState(() => _day = day),
            ),
          ),
          const SizedBox(height: 10),
          for (final task in _tasks)
            TapedRow(
              action: 'later',
              onAction: () => setState(
                () => _tasks
                  ..remove(task)
                  ..add(task),
              ),
              child: PaperTask(
                title: task,
                done: _done.contains(task),
                onPressed: () => setState(
                  () => _done.remove(task) || _done.add(task),
                ),
              ),
            ),
          const Spacer(),
          Row(
            children: [
              const Handwriting('water', color: Ink.pencil),
              const Spacer(),
              TallyStepper(
                value: _water,
                semanticLabel: 'Glasses of water',
                onChanged: (water) => setState(() => _water = water),
              ),
            ],
          ),
          const Spacer(flex: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Handwriting('energy', color: Ink.pencil),
              const SizedBox(width: 12),
              Expanded(
                child: PencilSlider(
                  value: _energy,
                  semanticLabel: 'Energy',
                  onChanged: (energy) => setState(() => _energy = energy),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Planner(),
  frame: DemoFrame.phone,
  brightness: Brightness.light,
);
