import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ActionLooks({super.key}) extends StatefulWidget {
  @override
  State<ActionLooks> createState() => _ActionLooksState();
}

class _ActionLooksState() extends State<ActionLooks> {
  final _rows = [
    for (var i = 0; i < 4; i++) GlassSwipeActionsController(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in _rows) {
        row.open();
      }
    });
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  static const _icon = Icon(CupertinoIcons.pin);

  Widget _row(
    GlassSwipeActionsController row,
    String label, {
    Widget? icon,
    bool showsTitle = true,
  }) => GlassListSection(
    children: [
      GlassSwipeActions(
        controller: row,
        trailing: [
          GlassSwipeAction(
            title: 'Pin',
            icon: icon,
            showsTitle: showsTitle,
            backgroundColor: GlassColors.systemIndigo,
            onPressed: () {},
          ),
        ],
        child: GlassListRow(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            heightFactor: 1,
            child: Text(label, textAlign: TextAlign.end),
          ),
        ),
      ),
    ],
  );

  @override
  // #docregion look
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _row(_rows[0], 'A title'),
      _row(_rows[1], 'An icon and a title', icon: _icon),
      _row(_rows[2], 'An icon alone', icon: _icon, showsTitle: false),
      _row(_rows[3], 'A tall row,\nthe title below', icon: _icon),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: ActionLooks()),
  height: 520,
  zoom: 1.2,
  padding: EdgeInsets.zero,
);
