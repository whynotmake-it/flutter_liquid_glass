import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripJournal({super.key}) extends StatefulWidget {
  @override
  State<TripJournal> createState() => _TripJournalState();
}

class _TripJournalState() extends State<TripJournal> {
  final _entry = TextEditingController(
    text:
        'Day three. We left the car at the last farm and walked in with the '
        'tent.\n\n'
        'The lake was still. Ana counted eleven herons before breakfast, and '
        'by noon the wind had turned the whole shore silver.\n\n'
        'Tomorrow the north path, if the weather holds. ',
  );

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 28),
    child: SizedBox(
      height: 170,
      child: GlassTextView(
        controller: _entry,
        semanticLabel: 'Journal',
        style: const GlassTextViewStyle(padding: EdgeInsets.all(18)),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: TripJournal(),
  backdrop: Backdrop.alpine,
  height: 440,
  zoom: 2,
);
