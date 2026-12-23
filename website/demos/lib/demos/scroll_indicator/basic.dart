import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FieldNotes({super.key}) extends StatelessWidget {
  static const _seen = [
    'Two herons on the weir',
    'First swallows of the year',
    'Fox tracks by the gate',
    'Elder in flower',
    'A hare, very close',
    'Rain until noon',
    'Bats over the barn',
    'Wild garlic, all of it',
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Field notes')),
    child: GlassContentScroll(
      child: ListView.builder(
        itemCount: 48,
        itemBuilder: (context, i) => GlassListRow(
          title: Text(_seen[i % _seen.length]),
          subtitle: Text('Day ${48 - i}'),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: FieldNotes(),
  frame: DemoFrame.phone,
  height: 600,
  zoom: 1.5,
);
