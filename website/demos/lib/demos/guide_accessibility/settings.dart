import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DisplaySettings({super.key}) extends StatefulWidget {
  @override
  State<DisplaySettings> createState() => _DisplaySettingsState();
}

class _DisplaySettingsState() extends State<DisplaySettings> {
  var _transparency = false;
  var _contrast = false;
  var _motion = false;
  var _text = false;

  Widget _row(String title, bool on, ValueSetter<bool> set) => GlassListRow(
    title: Text(title),
    accessories: [
      GlassListAccessory.custom(
        GlassSwitch(
          value: on,
          semanticLabel: title,
          onChanged: (on) => setState(() => set(on)),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: GlassListSection(
          children: [
            _row(
              'Reduce Transparency',
              _transparency,
              (on) => _transparency = on,
            ),
            _row('Increase Contrast', _contrast, (on) => _contrast = on),
            _row('Reduce Motion', _motion, (on) => _motion = on),
            _row('Larger Text', _text, (on) => _text = on),
          ],
        ),
      ),
      // #docregion look
      MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(_text ? 23 / 17 : 1),
        ),
        child: GlassTraitsOverride(
          data: GlassTraitsOverrideData(
            reduceTransparency: _transparency,
            highContrast: _contrast,
            reduceMotion: _motion,
          ),
          child: SizedBox.fromSize(size: tripSize, child: const TripScreen()),
        ),
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(width: 730, height: 440, child: DisplaySettings()),
  ),
  backdrop: Backdrop.coast,
  height: 460,
  padding: EdgeInsets.all(8),
);
