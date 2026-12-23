import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const MailFilter({super.key}) extends StatefulWidget {
  @override
  State<MailFilter> createState() => _MailFilterState();
}

class _MailFilterState() extends State<MailFilter> {
  static const _segments = [
    GlassSegment(value: 'all', label: Text('All')),
    GlassSegment(value: 'unread', label: Text('Unread')),
    GlassSegment(value: 'waiting', label: Text('Waiting for a reply')),
  ];
  var _filter = 'unread';

  void _pick(String filter) => setState(() => _filter = filter);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      GlassSegmentedControl<String>(
        segments: _segments,
        groupValue: _filter,
        onChanged: _pick,
      ),
      // #docregion look
      GlassSegmentedControl<String>(
        proportionalWidth: true,
        segments: _segments,
        groupValue: _filter,
        onChanged: _pick,
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 320, child: MailFilter()),
  height: 290,
  zoom: 2,
);
