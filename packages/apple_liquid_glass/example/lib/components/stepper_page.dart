import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/drop_stepper.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassStepper` on the bench.
class const StepperPage({super.key}) extends StatefulWidget {
  @override
  State<StepperPage> createState() => _StepperPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios(
    'iOS',
    'GlassStepper as it ships. Under X-ray it is drawn from its public parts.',
  ),
  style(
    'Style',
    'GlassStepper.styleFrom: the platter, the signs and the divider in '
        'colors of your own.',
  ),
  parts(
    'Parts',
    'GlassStepperStyle.builder: the platter and the signs kept, wider, with '
        'the count rolling between them.',
  ),
  raw(
    'Raw',
    'RawGlassStepper as three drops of glass. A held key swells and runs '
        'into the count.',
  ),
  size(
    'Size',
    'GlassStepperMetrics half again as large, signs and all.',
  ),
}

enum _Part(
  @override final Color color,
  @override final String tag,
  @override final String title,
  @override final String replaced,
) implements BenchPart {
  platter(
    Color(0xFF0A84FF),
    'platter',
    'GlassStepperPlatter',
    'its fill and divider: Style; kept at Parts',
  ),
  sign(
    Color(0xFFFF9F0A),
    'sign',
    'GlassStepperSign',
    'its color: Style; an icon of your own: decrementIcon, incrementIcon',
  ),
}

class _StepperPageState() extends State<StepperPage> {
  static const _mint = Color(0xFF2FB47C);
  static const _potSizes = ['Small', 'Medium', 'Large', 'Huge'];
  static const _wide = GlassStepperMetrics(
    size: Size(160, 40),
    dividerHeight: 0,
    signLength: 14,
    signThickness: 2,
    iconSize: 18,
  );
  static const _large = GlassStepperMetrics(
    size: Size(141, 48),
    dividerHeight: 36,
    signLength: 20,
    signThickness: 3,
    iconSize: 25,
  );

  var _value = 4.0;
  var _step = 1.0;
  var _wraps = false;
  var _repeats = true;
  var _chevrons = false;
  var _days = 7.0;
  var _pots = 3.0;
  var _pot = 1;

  void _onChanged(double value) => setState(() => _value = value);

  Widget _stepper(GlassStepperStyle? style) => GlassStepper(
    value: _value,
    max: 40,
    step: _step,
    wraps: _wraps,
    autorepeat: _repeats,
    semanticLabel: 'Pots',
    decrementIcon: _chevrons ? const Icon(CupertinoIcons.chevron_down) : null,
    incrementIcon: _chevrons ? const Icon(CupertinoIcons.chevron_up) : null,
    style: style,
    onChanged: _onChanged,
  );

  // The stepper drawn from its public parts, with [between] its signs.
  GlassStepperBuilder _parts({
    required Color fill,
    required Color sign,
    required Color divider,
    Widget? between,
  }) => (context, details) {
    Widget half(GlassStepperHalf half) => XrayPart(
      part: _Part.sign,
      tagAt: half == GlassStepperHalf.decrement ? XrayTag.below : XrayTag.none,
      child: GlassStepperSign(
        half: half,
        details: details,
        color: sign,
        limitColor: sign.withValues(alpha: 0.3),
      ),
    );
    return XrayPart(
      part: _Part.platter,
      child: GlassStepperPlatter(
        details: details,
        color: fill,
        dividerColor: divider,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            half(GlassStepperHalf.decrement),
            ?between,
            half(GlassStepperHalf.increment),
          ],
        ),
      ),
    );
  };

  Widget _build(BuildContext context, _Level level) {
    Color resolve(GlassDynamicColor color) =>
        GlassDynamicColor.resolve(color, context);
    final label = resolve(GlassColors.label);
    final stock = _parts(
      fill: resolve(GlassColors.tertiarySystemFill),
      sign: label,
      divider: resolve(GlassColors.tertiaryLabel),
    );
    final mintFill = _mint.withValues(alpha: 0.2);
    final mintLine = _mint.withValues(alpha: 0.5);
    final xray = XrayPart.isOn(context);
    return switch (level) {
      _Level.ios => _stepper(xray ? GlassStepperStyle(builder: stock) : null),
      _Level.style => _stepper(
        xray
            ? GlassStepperStyle(
                builder: _parts(
                  fill: mintFill,
                  sign: _mint,
                  divider: mintLine,
                ),
              )
            : GlassStepper.styleFrom(
                backgroundColor: mintFill,
                foregroundColor: _mint,
                dividerColor: mintLine,
              ),
      ),
      _Level.parts => _stepper(
        GlassStepperStyle(
          metrics: _wide,
          builder: _parts(
            fill: resolve(GlassColors.tertiarySystemFill),
            sign: label,
            divider: const Color(0x00000000),
            between: SizedBox(
              width: 52,
              child: Center(
                child: MotionNumericText(
                  '${_value.round()}',
                  style: TextStyle(
                    color: label,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      _Level.raw => DropStepper(
        value: _value,
        max: 40,
        step: _step,
        wraps: _wraps,
        autorepeat: _repeats,
        semanticLabel: 'Pots',
        onChanged: _onChanged,
      ),
      _Level.size => _stepper(
        GlassStepperStyle(metrics: _large, builder: xray ? stock : null),
      ),
    };
  }

  Widget _onStage(BuildContext context, _Level level) {
    final stepper = _build(context, level);
    if (level == _Level.parts || level == _Level.raw) return stepper;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 20,
      children: [
        SizedBox(
          width: 48,
          child: MotionNumericText(
            '${_value.round()}',
            style: TextStyle(
              color: GlassDynamicColor.resolve(GlassColors.label, context),
              fontSize: 34,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        stepper,
      ],
    );
  }

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassStepper',
    summary:
        'Two halves that count down and up. A held half repeats, faster the '
        'longer it is held.',
    stageHeight: 150,
    levels: _Level.values,
    builder: _onStage,
    preview: (context, level) =>
        FittedBox(fit: BoxFit.scaleDown, child: _build(context, level)),
    parts: _Part.values,
    onReset: () => setState(() {
      _value = 4;
      _step = 1;
      _wraps = false;
      _repeats = true;
      _chevrons = false;
    }),
    knobs: [
      BenchChoice<double>(
        'Step',
        value: _step,
        options: {1.0: '1', 2.0: '2', 5.0: '5'},
        onChanged: (step) => setState(() => _step = step),
      ),
      BenchToggle(
        'Wraps',
        semanticLabel: 'Wraps past 0 and 40',
        icon: CupertinoIcons.arrow_2_circlepath,
        value: _wraps,
        onChanged: (on) => setState(() => _wraps = on),
      ),
      BenchToggle(
        'Repeats',
        semanticLabel: 'Repeats when held',
        icon: CupertinoIcons.forward_fill,
        value: _repeats,
        onChanged: (on) => setState(() => _repeats = on),
      ),
      BenchToggle(
        'Chevrons',
        semanticLabel: 'Chevrons for minus and plus',
        icon: CupertinoIcons.chevron_up_chevron_down,
        value: _chevrons,
        onChanged: (on) => setState(() => _chevrons = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It speeds up',
        icon: CupertinoIcons.forward_fill,
        'Hold a half: it steps again and again, faster the longer it is held.',
      ),
      BenchNote(
        'It stops at the ends',
        icon: CupertinoIcons.nosign,
        'A half that cannot step further dims its sign and ignores a finger. '
            'With Wraps the count runs on from the other end.',
      ),
    ],
    uses: [
      BenchUse(
        'In a list',
        'A row shows the count as its detail and steps it at its end. '
            'GlassStepper.custom steps through names as well as numbers.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Days between watering'),
              detail: Text('${_days.round()}'),
              accessories: [
                GlassListAccessory.custom(
                  GlassStepper(
                    value: _days,
                    min: 1,
                    max: 30,
                    onChanged: (value) => setState(() => _days = value),
                  ),
                ),
              ],
            ),
            GlassListRow(
              title: const Text('Pots'),
              detail: Text('${_pots.round()}'),
              accessories: [
                GlassListAccessory.custom(
                  GlassStepper(
                    value: _pots,
                    max: 12,
                    onChanged: (value) => setState(() => _pots = value),
                  ),
                ),
              ],
            ),
            GlassListRow(
              title: const Text('Pot size'),
              detail: Text(_potSizes[_pot]),
              accessories: [
                GlassListAccessory.custom(
                  GlassStepper.custom(
                    semanticLabel: 'Pot size',
                    onDecrement: _pot == 0
                        ? null
                        : () => setState(() => _pot--),
                    onIncrement: _pot == _potSizes.length - 1
                        ? null
                        : () => setState(() => _pot++),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
