import 'package:apple_liquid_glass_example/looks/drop_search.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CoveFinder({super.key}) extends StatefulWidget {
  @override
  State<CoveFinder> createState() => _CoveFinderState();
}

class _CoveFinderState() extends State<CoveFinder> {
  static const _coves = ['Sirena', 'Salto', 'Pineda', 'Blanca', 'Rosa'];

  var _query = '';

  @override
  Widget build(BuildContext context) {
    final asked = _query.toLowerCase();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropSearch(
          placeholder: 'Coves on this coast',
          accent: const Color(0xFFE0492F),
          onChanged: (query) => setState(() => _query = query),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final cove in _coves)
              AnimatedOpacity(
                opacity: cove.toLowerCase().startsWith(asked) ? 1 : 0.25,
                duration: const Duration(milliseconds: 200),
                child: PhotoText(cove, weight: FontWeight.w700),
              ),
          ],
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: CoveFinder(),
  backdrop: Backdrop.coast,
  height: 380,
  zoom: 2,
);
