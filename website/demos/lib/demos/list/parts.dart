import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Mailboxes({super.key}) extends StatefulWidget {
  @override
  State<Mailboxes> createState() => _MailboxesState();
}

class _MailboxesState() extends State<Mailboxes> {
  static const _boxes = [
    (CupertinoIcons.tray_fill, 'Inbox', '12'),
    (CupertinoIcons.star_fill, 'Starred', '3'),
    (CupertinoIcons.paperplane_fill, 'Sent', ''),
    (CupertinoIcons.archivebox_fill, 'Archive', ''),
  ];

  var _shown = 'Inbox';

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassListSection(
    showsSeparators: false,
    style: GlassListSection.styleFrom(
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: GlassHighlightPaint(
                states: details.statesListenable,
                pressed: details.highlight,
                pressColor: const Color(0x555B4BD6),
                shape: const LiquidRoundedSuperellipse(radius: 20),
                inside: true,
                child: const SizedBox.expand(),
              ),
            ),
          ),
          details.content,
        ],
      ),
    ),
    children: [
      for (final (icon, name, count) in _boxes)
        GlassListRow(
          leading: Icon(icon),
          title: Text(name),
          detail: Text(count),
          selected: _shown == name,
          onPressed: () => setState(() => _shown = name),
        ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: Mailboxes()),
  height: 390,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
