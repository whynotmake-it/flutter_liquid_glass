import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer_example/playground/inspector/grouped_list.dart';
import 'package:liquid_glass_renderer_example/playground/playground_state.dart';

/// Refraction controls for the layer-wide settings, and the lit rim of a
/// direct appearance.
class MaterialSections extends StatelessWidget {
  const MaterialSections({required this.material, super.key});

  final ValueNotifier<GlassMaterial> material;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: material,
      builder: (context, value, _) {
        final settings = value.custom;
        void edit(LiquidGlassSettings next) =>
            material.value = material.value.withSettings(next);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InspectorCard(
              header: 'Refraction',
              children: [
                SliderRow(
                  title: 'Height',
                  value: settings.refractionHeight,
                  min: 0,
                  max: 60,
                  format: _points,
                  onChanged: (v) =>
                      edit(settings.copyWith(refractionHeight: v)),
                ),
                SliderRow(
                  title: 'Amount',
                  value: settings.refractionAmount,
                  min: 0,
                  max: 120,
                  format: _points,
                  onChanged: (v) =>
                      edit(settings.copyWith(refractionAmount: v)),
                ),
                SliderRow(
                  title: 'Backdrop Shrink',
                  value: settings.lens.shrink,
                  min: 0,
                  max: 0.5,
                  format: (v) => v.toStringAsFixed(2),
                  onChanged: (v) => edit(
                    settings.copyWith(lens: settings.lens.copyWith(shrink: v)),
                  ),
                ),
                SliderRow(
                  title: 'Dispersion',
                  value: dispersionToTrack(settings.lens.dispersion),
                  min: -1,
                  max: 1,
                  format: (t) => trackToDispersion(t).toStringAsFixed(3),
                  onChanged: (t) => edit(
                    settings.copyWith(
                      lens: settings.lens.copyWith(
                        dispersion: trackToDispersion(t),
                      ),
                    ),
                  ),
                ),
                SliderRow(
                  title: 'Blur',
                  value: settings.blur ?? 0,
                  min: 0,
                  max: 30,
                  format: (v) => settings.blur == null ? 'iOS 27' : _points(v),
                  onChanged: (v) => edit(settings.copyWith(blur: v)),
                ),
                SwitchRow(
                  title: 'Fit Small Shapes',
                  value: settings.refractionFitsShape,
                  onChanged: (v) =>
                      edit(settings.copyWith(refractionFitsShape: v)),
                ),
              ],
            ),
            if (settings.colorModel
                case final LiquidGlassDirectColorModel direct) ...[
              const SizedBox(height: 28),
              InspectorCard(
                header: 'Lighting',
                children: [
                  SliderRow(
                    title: 'Glint',
                    value: direct.glintStrength ?? _regularRim.glint,
                    min: 0,
                    max: 2,
                    format: (v) => v.toStringAsFixed(2),
                    onChanged: (v) => material.value = value.withColorModel(
                      _rimOf(direct, glint: v),
                    ),
                  ),
                  SliderRow(
                    title: 'Contour',
                    value:
                        direct.contourStrength ??
                        _regularRim.contourIn(value.brightness),
                    min: 0,
                    max: 1,
                    format: (v) => v.toStringAsFixed(2),
                    onChanged: (v) => material.value = value.withColorModel(
                      _rimOf(direct, contour: v),
                    ),
                  ),
                  SliderRow(
                    title: 'Inner Shadow',
                    value:
                        direct.bevelShadowStrength ?? _regularRim.bevelShadow,
                    min: 0,
                    max: 1,
                    format: (v) => v.toStringAsFixed(2),
                    onChanged: (v) => material.value = value.withColorModel(
                      _rimOf(direct, bevelShadow: v),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 28),
          ],
        );
      },
    );
  }
}

String _points(double value) => '${value.toStringAsFixed(1)} pt';

// The rim a direct color model lights where it names no strength: regular
// glass's, shown on the sliders until one is moved.
const _regularRim = (
  glint: 0.6,
  bevelShadow: 0.036,
  contourIn: _regularContour,
);

double _regularContour(Brightness brightness) =>
    brightness == Brightness.dark ? 0.88 : 0.43;

// [direct] with the rim strengths given in place of its own.
LiquidGlassColorModel _rimOf(
  LiquidGlassDirectColorModel direct, {
  double? glint,
  double? contour,
  double? bevelShadow,
}) => LiquidGlassColorModel.direct(
  saturation: direct.saturation,
  transmissionGamma: direct.transmissionGamma,
  vibrancy: direct.vibrancy,
  glintStrength: glint ?? direct.glintStrength,
  contourStrength: contour ?? direct.contourStrength,
  contourDirectionality: direct.contourDirectionality,
  bevelShadowStrength: bevelShadow ?? direct.bevelShadowStrength,
);

/// Largest dispersion on the slider. At ±2 one channel no longer refracts and
/// the other refracts twice as far; beyond it the channels cross over.
const maxDispersion = 2.0;

/// Maps dispersion onto a cubic track so the middle third covers the subtle
/// values real glass uses (iOS 27's loupe is about −0.07).
double dispersionToTrack(double dispersion) {
  final normalized = (dispersion / maxDispersion).clamp(-1.0, 1.0);
  return normalized.sign * math.pow(normalized.abs(), 1 / 3);
}

/// Inverse of [dispersionToTrack], snapping the centre of the track to `0`.
double trackToDispersion(double track) {
  if (track.abs() < 0.05) return 0;
  return maxDispersion * track * track * track;
}
