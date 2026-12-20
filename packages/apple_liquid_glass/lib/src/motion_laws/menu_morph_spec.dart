import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/liquid_morph_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_values.dart';

/// The tuning of UIKit's morph between a control and the surface it opens,
/// such as a button turning into its menu.
///
/// The defaults are iOS 27's liquid morph ([LiquidMorphTuning]), as a glass
/// button's menu runs it: the opening ([eject]) and closing ([absorb]) of the
/// main shape on their own springs. iOS divides time by [speed], so the
/// effective response of every spring is its response times [speed]. The
/// rest of the morph's tuning drives nothing here: kick 0.35 / 0.8, settle
/// 0.5 / 0.8, blur in 0.3 / 1, a second step 0.03 s late, intermediate
/// shape ratios 0.25 growing and 0.9 shrinking, genie scale 0.4, and the
/// blur out on 0.45 / 0.8, which blurs a shape's content by a radius of 4
/// and scales it by lerp(1.65, 1.2, clamp((h - 215) / 305, 0, 1)) for a
/// shape h points tall: 1.65 up to 215, 1.2 from 520. A button's look
/// here blurs by the same radius ([MenuTuning.crossfadeBlur]) but widens
/// as the device shows it ([MenuTuning.lookStretch]).
///
/// Measured (liquid-morph-transitions passport, "Spec").
///
/// A menu's presentation runs beside the morph, on springs of its own
/// ([MenuDim]): it moves the menu between its frame and its dismissed
/// layout, which a glass button's menu shows only through the morph.
///
/// [context] is the morph of a context menu, which grows out of a blob at
/// the held view's center beside the lifted preview instead of out of a
/// button.
class const MenuMorphSpec({
  /// The spring of the main shape while it opens.
  final Spring eject = LiquidMorphTuning.eject,

  /// The spring of the main shape while it closes.
  final Spring absorb = LiquidMorphTuning.absorb,

  /// The speed multiplier UIKit applies to the morph.
  final double speed = LiquidMorphTuning.speed,

  /// Whether the menu and source shapes ring with their measured kicks: the
  /// menu shape's open kick and close strike and the source shape's kick.
  ///
  /// A context menu has no source shape and its menu follows the plain spring.
  final bool kicks = true,

  /// Whether the menu and source shapes fuse into one silhouette while they
  /// part and meet.
  ///
  /// The context menu draws its preview on glass of its own, which the menu
  /// never fuses with.
  final bool fuses = true,
}) {
  /// Creates a morph spec from explicit values.
  this;

  /// [spring] as it runs at [speed]: its response times [speed], its
  /// damping ratio unchanged.
  Spring atSpeed(Spring spring) => Spring.response(
    spring.response * speed,
    dampingRatio: spring.dampingRatio,
  );

  /// UIKit's liquid morph tuning.
  ///
  /// Measured (liquid-morph-transitions passport, "Spec").
  static const standard = MenuMorphSpec();

  static const _contextSpring = Spring.response(0.284, dampingRatio: 0.81);

  /// The morph of UIKit's context menu: the menu grows out of its blob and
  /// retracts into it on one spring both ways, response 0.284 s and damping
  /// ratio 0.81, the spring the preview resizes on, without kicks and
  /// without fusing with the preview.
  ///
  /// Fitted to an iPhone 16 Pro (context-menu passport, "Spec").
  static const context = MenuMorphSpec(
    eject: _contextSpring,
    absorb: _contextSpring,
    speed: 1,
    kicks: false,
    fuses: false,
  );
}
