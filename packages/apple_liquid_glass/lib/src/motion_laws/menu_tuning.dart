import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_interaction.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_morph_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_values.dart';
import 'package:apple_liquid_glass/src/motion_laws/touch_glow.dart';
import 'package:flutter/painting.dart';

/// The tuning of a glass button's menu, as measured on iOS 27.
///
/// Lengths are logical pixels, times seconds.
///
/// Fidelity: the morph springs are measured ([MenuMorphSpec]). The
/// subject is a `UIButton` with a glass configuration whose menu is its
/// primary action. A value from another source says so on itself.
///
/// Fitted to recordings of an iPhone 16 Pro: the delays, kicks, fades and
/// metrics of the menu (menu-button passport, "Spec - progress and shapes",
/// "Spec - look and content" and "Spec - placement and triggers"), and the
/// submenu cards' springs, delays and card laws, from its menu list frames
/// and film (menu-api passport, "Measured").
class const MenuTuning({
  /// The morph tuning the menu's open and close springs come from.
  final MenuMorphSpec morph = MenuMorphSpec.standard,

  /// How the page under the menu dims, or null for a menu that leaves it
  /// as it is.
  final MenuDim? dim,

  /// How the menu moves under Reduce Motion.
  final MenuReducedMotion reduced = MenuReducedMotion.tap,

  /// The corner radius of the open menu.
  final double cornerRadius = 32,

  /// The corner radius the opening shape starts from before it eases to
  /// [cornerRadius]; the shape stays a capsule while it is smaller than
  /// this.
  final double openingRadius = 195.4,

  /// Seconds the corner radius lags behind the opening.
  final double radiusDelay = 0.098,

  /// The scale the button shrinks to inside the open menu.
  final double sourceEndScale = 0.25,

  /// How far the shrinking button travels toward the menu center, as a
  /// fraction of the distance.
  final double sourceTravel = 0.25,

  /// How close the source's shape must be to its rest for a close to end, half
  /// a pixel at 3x.
  ///
  /// The springs ring on for about 250 ms more, moving nothing the eye can see,
  /// while the menu's layer keeps its glass on screen and the real source stays
  /// hidden. Ending here is near, not identical: the last sixth of a point of
  /// the ring is skipped.
  final double sourceReturnTolerance = 0.17,

  /// How long a close runs before it may end at [sourceReturnTolerance]: past
  /// the close's kick, which peaks at about 0.15 s and is down to half a point
  /// by 0.4 s.
  final double sourceReturnAfter = 0.4,

  /// How far past the sides of a bar capsule holding one item a tap's menu
  /// lands: the settled right edge is 388 against the capsule's 386.
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "What morphs, and
  /// where it lands").
  final double capsuleAloneLanding = 2,

  /// How far past the sides of a bar capsule holding several items a tap's
  /// menu lands, whichever item opened it: the settled right edge is 389.33
  /// against the capsule's 386 with two and with three items.
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "What morphs, and
  /// where it lands").
  final double capsuleSharedLanding = 3.33,

  /// How far past the sides of a bar capsule a hold's menu lands: the settled
  /// right edge is 394 against the capsule's 386 with three items.
  ///
  /// Used for any number of items, which is an approximation.
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "What morphs, and
  /// where it lands").
  final double capsuleHoldLanding = 8,

  /// The blur radius of the button's look per unit of progress.
  final double crossfadeBlur = 4,

  /// Seconds ahead at which the fades of the button's look and of the
  /// content read the progress spring.
  ///
  /// The fades lead the shapes by this much, so they run a little ahead of
  /// the geometry in both directions: the look leaves and the content
  /// arrives early while the menu opens, and the content leaves and the
  /// look returns early while it closes.
  final double fadeLead = 0.015,

  /// The progress up to which the button's look stays fully opaque.
  final double lookFadeStart = 0.07,

  /// The progress at which the button's look has faded out.
  ///
  /// The look leaves early: it is gone while the menu shape is still
  /// small, and it comes back only once the closing shape is nearly the
  /// button again.
  final double lookFadeEnd = 0.42,

  /// How much wider the button's look grows per unit of progress, on top
  /// of the button shape's scale; its height follows the shape alone.
  final double lookStretch = 2.5,

  /// The progress at which the menu content starts to appear.
  ///
  /// The content is in the drop from the start: its opacity follows the
  /// progress, so it is half there when the drop is half grown.
  final double contentFadeStart = 0,

  /// The progress at which the menu content is fully opaque.
  final double contentFadeEnd = 1,

  /// The progress at which the content of a closing menu has faded out.
  ///
  /// The content leaves faster than it came: a close fades it linearly
  /// from the opacity it had to nothing at this progress, so it is gone
  /// while the shape is still more than half grown. A re-open fades it
  /// back in from where it was to full at [contentFadeEnd].
  final double contentCloseFadeEnd = 0.53,

  /// How much the content swells past the menu shape's scale with the
  /// shape's kick, per unit of kick relative to the menu height.
  ///
  /// The content rides the menu shape: it is scaled with it, plus this
  /// swell, so it unfolds out of the drop instead of being revealed at
  /// its final size.
  final double contentKickScale = 1.45,

  /// The blur radius of the content, in logical pixels on screen, at
  /// progress 0; it falls linearly to nothing at progress 1.
  final double contentBlur = 8,

  /// The extra blur radius of the content per unit of the menu shape's
  /// kick relative to the menu height.
  final double contentKickBlur = 6,

  /// Seconds between the release of a tap and the start of the opening.
  ///
  /// Fitted to the start of the glass in device captures (menu-button
  /// passport, "Spec - placement and triggers").
  final double tapOpenDelay = 0.089,

  /// Seconds a held finger needs to open the menu without a release.
  final double holdDuration = 0.22,

  /// How far around the source's body ([MenuSource.body]) a touch counts
  /// as one on the source.
  final PressReach reach = glassButtonReach,

  /// Seconds between a release that dismisses and the start of the
  /// closing.
  ///
  /// Fitted to the start of the glass in device outside dismissals (menu-api
  /// passport, "Open").
  final double dismissDelay = 0.059,

  /// Seconds between the opening and the start of the closing when the
  /// touch that closes the menu was released before the menu appeared.
  ///
  /// Measured on the device: the close starts this long after the opening
  /// whenever the release came, so the menu always reaches about 0.17 of its
  /// progress (menu-button passport, "Spec - placement and triggers").
  final double earlyCloseDelay = 0.016,

  /// Seconds between the release on a row and its action.
  final double actionDelay = 0.016,

  /// Seconds between a touch and the start of the button's press growth.
  final double pressDelay = 0.015,

  /// The time constant, in seconds, over which the closing button lets go
  /// of the scale it had when the menu opened.
  final double sourceRelax = 0.05,

  /// The spring of the menu shape's kick while the menu opens.
  ///
  /// The kick is a second degree of freedom driven by the progress
  /// spring: while opening, it chases [openKickGain] times the velocity
  /// of the opening spring on this spring.
  final Spring openKickSpring = const Spring.response(
    0.2048,
    dampingRatio: 0.651,
  ),

  /// The gain of the opening kick, in pixels per unit of progress
  /// velocity, for a menu 146 pixels tall; other heights scale it by an
  /// amplitude interpolated over measured menu heights.
  final double openKickGain = 4.229,

  /// The spring the menu shape's closing kick rings on.
  final Spring closeKickSpring = const Spring.response(
    0.3396,
    dampingRatio: 0.8425,
  ),

  /// The velocity, in pixels per second, a close strikes the menu
  /// shape's kick with, for a menu 146 pixels tall; other heights scale
  /// it by their measured closing amplitude.
  ///
  /// The close kicks the menu shape away from the button, the same way
  /// the opening does; the kick it still carries from the opening rings
  /// out on [closeKickSpring] together with the strike.
  final double closeKickImpulse = 1450,

  /// Seconds between the start of a close and its strike on the menu
  /// shape.
  final double closeKickDelay = 0.012,

  /// The kick, in pixels for a menu 146 pixels tall, past which a close
  /// no longer strikes: the strike shrinks linearly with the kick the
  /// menu shape still carries, so a close during the opening only tops
  /// it up.
  final double closeKickReach = 31.7,

  /// The spring of the button shape's kick.
  final Spring sourceKickSpring = const Spring.response(
    0.3102,
    dampingRatio: 0.6335,
  ),

  /// The gain of the button shape's kick while the menu closes, in pixels per
  /// unit of progress velocity, for a menu 146 pixels tall (other heights scale
  /// it by their measured amplitude); the closing progress runs backward, so
  /// the button shape is kicked toward the button's side.
  ///
  /// The button shape has no kick while the menu opens.
  final double sourceKickGain = 2.02,

  /// The smallest gap a centered menu keeps from the safe area's sides;
  /// a menu that would come closer aligns with the button's edge instead.
  final double edgeMargin = defaultEdgeMargin,

  /// The diameter of the glow under a finger on the menu, drawn through a
  /// vibrant color matrix.
  ///
  /// Its peak is [flex]'s little glow opacity, 0.5; the menu has no wash
  /// ([flex]'s big glow opacity is 0). It follows the tab bar's law
  /// ([TouchGlowMotion]): a finger dragged 50 pt doubles it at half the
  /// strength, which is how a finger sliding over the rows lights the whole
  /// menu faintly.
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "Spec - touch glow
  /// on the open menu").
  final double glowDiameter = 160,

  /// Seconds after a touch before the glow rises.
  ///
  /// Fitted to device captures (menu-button passport, "Spec - touch glow on
  /// the open menu").
  final double glowRiseLag = 0.03,

  /// Seconds the glow rises at least before a lift lets it fall: a tap on a row
  /// lets the rise finish, where a long hold falls 26 ms after its lift.
  ///
  /// The value is the rise spring's response; the captures' spread around it is
  /// not modelled.
  ///
  /// Fitted to device captures (menu-button passport, "Spec - touch glow on
  /// the open menu").
  final double glowMinimumLit = 0.1,

  /// The flex of the open menu under a finger: UIKit's flex interaction spec
  /// for menus, [FlexSpec.menu], applied by [flexTargets] and
  /// [chaseFlexChannel].
  ///
  /// Measured (menu-button passport, "Spec - finger dragged on and off the open
  /// menu").
  final FlexSpec flex = FlexSpec.menu,

  /// The points a finger moving inside the open menu adds to the stretch
  /// per menu size it travels: inside, the menu moves `40 / 6000` of the
  /// finger's travel along an axis, beyond its edge `W / 6000` (or
  /// `H / 6000`) per point further out ([flexTargets]).
  ///
  /// Measured (menu-button passport, "Spec - finger dragged on and off the open
  /// menu").
  final double flexInBoundsPoints = 40,

  /// The spring of the flex's pulse channel, a tracking spring: it chases the
  /// finger's vertical travel, and its velocity, in points per second of the
  /// channel's own clock, sizes the pulse ([flexTargets]).
  ///
  /// How the channel steps it is [flexPulseRate] and [flexPulseRetargetStep].
  ///
  /// Measured (menu-button passport, "Spec - finger dragged on and off the open
  /// menu").
  final Spring flexPulseSpring = const Spring.response(
    0.574,
    dampingRatio: 0.548,
  ),

  /// How many times a second the pulse channel steps [flexPulseSpring]
  /// while a finger is on the open menu.
  ///
  /// Measured on an iPhone 16 Pro at 120 Hz, where the channel publishes
  /// every fourth frame (menu-button passport, "Spec - finger dragged on and
  /// off the open menu"). An approximation: the rule UIKit schedules the
  /// channel by from touches alone is not known; this fixed rate, counted
  /// from the touch-down, is the one observed at that refresh rate and is not
  /// known for other rates or Reduce Motion.
  final double flexPulseRate = 30,

  /// The spring time, in seconds, one channel step advances
  /// [flexPulseSpring] by when the finger moved since the previous step;
  /// a step with the finger held advances it by the time that passed.
  ///
  /// So while the finger moves the spring's clock runs at half the wall time
  /// and its velocity, which the pulse reads, runs twice the rate its value
  /// changes at.
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "Spec - finger
  /// dragged on and off the open menu"); an approximation like
  /// [flexPulseRate].
  final double flexPulseRetargetStep = 1 / 60,

  /// Seconds from a touch's time stamp to the open menu's flex answering it:
  /// UIKit delivers the touch to its gesture after about 15 ms and shows the
  /// result on the next 120 Hz frame.
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "Spec - finger
  /// dragged on and off the open menu").
  final double flexDelay = 0.023,

  /// The largest fusion radius: the standard deviation, in pixels, of the
  /// Gaussian that blurs the distance field of the two shapes, which only that
  /// blur joins.
  ///
  /// It rises to this at every open and close and falls back to 0.
  ///
  /// Measured on an iPhone 16 Pro, where a blur of this deviation reproduces
  /// the filmed silhouettes, the neck included (menu-button passport, "Spec -
  /// progress and shapes").
  final double fusionRadius = 20,

  /// The amplitude of the closing fusion envelope, in pixels; the envelope
  /// peaks at 19.7 because its fall starts before its rise ends.
  ///
  /// Fitted to the device's logged blur radius (menu-button passport,
  /// "Implementation notes").
  final double fusionCloseAmplitude = 20.95,

  /// The time constant, in seconds, of the fusion's rise when the menu
  /// opens.
  ///
  /// Fitted to the device's logged blur radius (menu-button passport,
  /// "Implementation notes").
  final double fusionOpenRise = 0.0161,

  /// The time constant, in seconds, of the fusion's rise when the menu
  /// closes.
  ///
  /// Fitted to the device's logged blur radius (menu-button passport,
  /// "Implementation notes").
  final double fusionCloseRise = 0.0213,

  /// Seconds after an open at which the fusion starts to fall.
  ///
  /// Fitted to the device's logged blur radius (menu-button passport,
  /// "Implementation notes").
  final double fusionOpenHold = 0.199,

  /// Seconds after a close at which the fusion starts to fall.
  ///
  /// Fitted to the device's logged blur radius (menu-button passport,
  /// "Implementation notes").
  final double fusionCloseHold = 0.057,

  /// The spring the fusion falls on, critically damped.
  ///
  /// This envelope fit is independent of [MenuMorphSpec.atSpeed], which scales
  /// the progress springs.
  ///
  /// Fitted to the device's logged blur radius (menu-button passport,
  /// "Implementation notes").
  final Spring fusionSpring = const Spring.response(0.4286),

  /// The fusion radius under which the container drops its blur.
  ///
  /// Measured on the device, whose logged radius jumps from 0.18 to 0
  /// (menu-button passport, "Implementation notes").
  final double fusionCutoff = 0.2,

  /// The spring a submenu card grows out of its row on, over the root menu:
  /// one spring for every property.
  final Spring submenuSpring = const Spring.response(0.395, dampingRatio: 0.86),

  /// Seconds between the release on a submenu row of the root menu and
  /// the start of its card.
  final double submenuDelay = 0.076,

  /// The spring of a card opened from another card.
  final Spring deeperSubmenuSpring = const Spring.response(
    0.405,
    dampingRatio: 0.84,
  ),

  /// Seconds between the release on a submenu row of a card and the
  /// start of the next card.
  final double deeperSubmenuDelay = 0.04,

  /// The spring a card shrinks back into its row on, critically damped.
  final Spring backSpring = const Spring.response(0.4),

  /// Seconds between the release on a card's header and the start of the
  /// way back.
  final double backDelay = 0.022,

  /// Seconds a held finger rests on a submenu row before its card opens.
  final double hoverOpenDelay = 0.525,

  /// Seconds between the release on a row of a card and its action.
  final double submenuActionDelay = 0.019,

  /// Seconds between the release on a row of a card and the start of the
  /// whole menu's close; a release on a root row closes after
  /// [dismissDelay].
  final double submenuCloseDelay = 0.031,

  /// Seconds between the release on a row that keeps the menu open and
  /// its action.
  final double keptActionDelay = 0.02,

  /// The scale of every card under an open card, per card above it,
  /// about the top center of the menu, including its glass platter.
  final double parentScale = 0.97,

  /// The opacity of the rows of a card under an open card.
  final double parentRowOpacity = 0.5,

  /// The width a card starts at, centered on its row.
  final double cardStartWidth = 230,

  /// How far above its row's center an open card's top sits: the header
  /// centers 5 pt above the row.
  final double cardLead = 36,

  /// The card progress at which a growing card's rows are fully shown:
  /// they read at full contrast while the card is still small, clipped by
  /// its edges rather than faded.
  final double cardRowsFadeIn = 0.25,

  /// The fraction of its progress at the start of the way back by which a
  /// card's rows have faded out, while the card is still over half its size.
  ///
  /// The header is not faded: it turns back into the row it came from.
  final double cardRowsFadeOut = 0.55,

  /// The card progress below which the card's platter fades, as the
  /// square root of progress over this value: the shrunk card still shows
  /// as a pill around its row at a quarter of its progress and fades out as
  /// it reaches the row.
  final double cardPlatterFade = 0.3,

  /// The card progress at which a growing card's header title starts to
  /// turn from the row's regular weight to its bold one.
  final double cardHeaderBoldStart = 0.15,

  /// The card progress at which a growing card's header title is bold.
  final double cardHeaderBoldEnd = 0.35,

  /// The card progress at which a growing card's chevron has turned from
  /// pointing at the trailing edge to pointing down (read by eye from film).
  final double cardChevronTurn = 0.4,

  /// The fraction of its progress at the start of the way back at which
  /// a card's chevron points at the trailing edge again (read by eye from
  /// film).
  final double cardChevronBack = 0.2,

  /// The fraction of its progress at the start of the way back at which a
  /// card's header title is regular again: bold on one frame, regular on the
  /// next.
  final double cardHeaderBoldBack = 0.9,

  /// The menu progress at which the top card's rows and platter have
  /// faded out while the whole menu closes: UIKit shrinks the open card
  /// with the menu shape at full contrast and without the content blur of
  /// the root list, fading it only near the end.
  final double cardCloseFadeEnd = 0.2,

  /// The progress span over which opening content approaches the open card's
  /// center.
  ///
  /// Closing stacks use [cardContainerSpring] instead.
  final double cardCloseCenter = 0.5,

  /// The closing spring of the submenu lists' container, independent of the
  /// glass.
  ///
  /// Fitted to the device's window bounds (menu-api passport, "Open").
  final Spring cardContainerSpring = const Spring.response(
    0.35,
    dampingRatio: 0.85,
  ),

  /// The container's delay after the close starts, in seconds: it and the
  /// menu glass start together.
  ///
  /// Fitted to the device's records (menu-api passport, "Open").
  final double cardContainerDelay = 0,

  /// The width the 250 point list container shrinks to.
  ///
  /// Measured on the device (menu-api passport, "Measured").
  final double cardContainerEndWidth = 50,

  /// The progress below which a card on its way back is gone: the pill it
  /// leaves around its row disappears at once.
  final double cardGone = 0.007,

  /// The spring the menu grows on when its content gets taller while it is
  /// open: a row added through `updateVisibleMenu`, or a deferred group
  /// answered.
  ///
  /// Fitted to the device (menu-api passport, "Measured").
  final Spring growSpring = const Spring.response(0.565, dampingRatio: 0.84),

  /// Seconds between a content change (the action that made it) and the
  /// start of the growth.
  ///
  /// Fitted to the device (menu-api passport, "Measured").
  final double growDelay = 0.045,

  /// The spring the menu shrinks on when its content gets shorter,
  /// critically damped.
  ///
  /// Fitted to the device (menu-api passport, "Measured").
  final Spring shrinkSpring = const Spring.response(0.4),

  /// Seconds between a content change and the start of the shrink.
  ///
  /// Fitted to the device (menu-api passport, "Measured").
  final double shrinkDelay = 0.03,

  /// The spring a row's highlight slides on to the row the finger or the
  /// keys move to.
  ///
  /// Fitted to the iOS 27 simulator; not confirmed on a device (menu-button
  /// passport, "How UIKit renders it").
  final Spring highlightSpring = const Spring.response(0.12, dampingRatio: 1),

  /// The spring that opens the menu in place of the morph's eject spring
  /// ([openSpring]), or null for the morph's.
  final Spring? _open,

  /// The spring that closes the menu in place of the morph's absorb spring
  /// ([closeSpring]), or null for the morph's.
  final Spring? _close,
}) {
  /// Creates a tuning from explicit values.
  this;

  /// This tuning with an app's springs and hold in place of the measured
  /// ones: [open] and [close] open and close the menu ([openSpring],
  /// [closeSpring]), [holdDuration] is the hold that opens it, [submenu]
  /// moves every card, out of its row and back ([submenuSpring],
  /// [deeperSubmenuSpring], [backSpring]), and [highlight] slides the
  /// highlight ([highlightSpring]). A null keeps this tuning's.
  ///
  /// [reduced] keeps its own springs, and under Reduce Motion the menu
  /// opens and closes on [measuredOpenSpring] and [measuredCloseSpring].
  MenuTuning copyWith({
    Spring? open,
    Spring? close,
    double? holdDuration,
    Spring? submenu,
    Spring? highlight,
  }) => MenuTuning(
    morph: morph,
    dim: dim,
    reduced: reduced,
    cornerRadius: cornerRadius,
    openingRadius: openingRadius,
    radiusDelay: radiusDelay,
    sourceEndScale: sourceEndScale,
    sourceTravel: sourceTravel,
    sourceReturnTolerance: sourceReturnTolerance,
    sourceReturnAfter: sourceReturnAfter,
    capsuleAloneLanding: capsuleAloneLanding,
    capsuleSharedLanding: capsuleSharedLanding,
    capsuleHoldLanding: capsuleHoldLanding,
    crossfadeBlur: crossfadeBlur,
    fadeLead: fadeLead,
    lookFadeStart: lookFadeStart,
    lookFadeEnd: lookFadeEnd,
    lookStretch: lookStretch,
    contentFadeStart: contentFadeStart,
    contentFadeEnd: contentFadeEnd,
    contentCloseFadeEnd: contentCloseFadeEnd,
    contentKickScale: contentKickScale,
    contentBlur: contentBlur,
    contentKickBlur: contentKickBlur,
    tapOpenDelay: tapOpenDelay,
    holdDuration: holdDuration ?? this.holdDuration,
    reach: reach,
    dismissDelay: dismissDelay,
    earlyCloseDelay: earlyCloseDelay,
    actionDelay: actionDelay,
    pressDelay: pressDelay,
    sourceRelax: sourceRelax,
    openKickSpring: openKickSpring,
    openKickGain: openKickGain,
    closeKickSpring: closeKickSpring,
    closeKickImpulse: closeKickImpulse,
    closeKickDelay: closeKickDelay,
    closeKickReach: closeKickReach,
    sourceKickSpring: sourceKickSpring,
    sourceKickGain: sourceKickGain,
    edgeMargin: edgeMargin,
    glowDiameter: glowDiameter,
    glowRiseLag: glowRiseLag,
    glowMinimumLit: glowMinimumLit,
    flex: flex,
    flexInBoundsPoints: flexInBoundsPoints,
    flexPulseSpring: flexPulseSpring,
    flexPulseRate: flexPulseRate,
    flexPulseRetargetStep: flexPulseRetargetStep,
    flexDelay: flexDelay,
    fusionRadius: fusionRadius,
    fusionCloseAmplitude: fusionCloseAmplitude,
    fusionOpenRise: fusionOpenRise,
    fusionCloseRise: fusionCloseRise,
    fusionOpenHold: fusionOpenHold,
    fusionCloseHold: fusionCloseHold,
    fusionSpring: fusionSpring,
    fusionCutoff: fusionCutoff,
    submenuSpring: submenu ?? submenuSpring,
    submenuDelay: submenuDelay,
    deeperSubmenuSpring: submenu ?? deeperSubmenuSpring,
    deeperSubmenuDelay: deeperSubmenuDelay,
    backSpring: submenu ?? backSpring,
    backDelay: backDelay,
    hoverOpenDelay: hoverOpenDelay,
    submenuActionDelay: submenuActionDelay,
    submenuCloseDelay: submenuCloseDelay,
    keptActionDelay: keptActionDelay,
    parentScale: parentScale,
    parentRowOpacity: parentRowOpacity,
    cardStartWidth: cardStartWidth,
    cardLead: cardLead,
    cardRowsFadeIn: cardRowsFadeIn,
    cardRowsFadeOut: cardRowsFadeOut,
    cardPlatterFade: cardPlatterFade,
    cardHeaderBoldStart: cardHeaderBoldStart,
    cardHeaderBoldEnd: cardHeaderBoldEnd,
    cardChevronTurn: cardChevronTurn,
    cardChevronBack: cardChevronBack,
    cardHeaderBoldBack: cardHeaderBoldBack,
    cardCloseFadeEnd: cardCloseFadeEnd,
    cardCloseCenter: cardCloseCenter,
    cardContainerSpring: cardContainerSpring,
    cardContainerDelay: cardContainerDelay,
    cardContainerEndWidth: cardContainerEndWidth,
    cardGone: cardGone,
    growSpring: growSpring,
    growDelay: growDelay,
    shrinkSpring: shrinkSpring,
    shrinkDelay: shrinkDelay,
    highlightSpring: highlight ?? highlightSpring,
    open: open ?? _open,
    close: close ?? _close,
  );

  /// The smallest gap a menu keeps from the safe area's sides, where its
  /// host sets no other.
  ///
  /// Measured on a device.
  static const double defaultEdgeMargin = 8;

  /// The numerical integration step of the measured driven kicks, in
  /// seconds: the kicks step on a fixed grid of it in motion time.
  ///
  /// Fitted to the device's recordings: the kicks, stepping this long
  /// between frame samples (menu-button passport, "Spec - progress and
  /// shapes"). NEAR: on the fixed grid the menu kick stays within 0.85 pt
  /// of that at its 31 pt peak and the button kick within 0.08 pt.
  static const double kickIntegrationStep = 0.001;

  /// The driven kick displacement considered at rest, in points.
  static const double kickRestValue = 0.01;

  /// The driven kick velocity considered at rest, in points per second.
  static const double kickRestVelocity = 0.1;

  /// How far, in points, a finger that touched down beside the menu moves
  /// before the menu closes under it.
  ///
  /// The recordings do not tell a distance from a time; a still finger holds
  /// the menu open until its lift (NEAR).
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "Submenu and
  /// outside touches").
  static const double outsideMoveClose = 18;

  /// The largest move, in points, of a menu edge that the flex pulse
  /// channel may still make once it stops stepping while a finger rests.
  ///
  /// A NEAR trade, not a measured value (0.75 px on a 3x screen at most;
  /// the bound is the channel's largest possible remaining swing, the swing
  /// itself is smaller): the channel ([MenuTuning.flexPulseSpring]) stops
  /// stepping once what is left of it cannot move an edge by more than this,
  /// and the shape keeps that remainder until the finger moves or lifts.
  /// Without it a few points of slide on a row keep the menu drawing a frame
  /// per channel step through about 0.7 s of sub-pixel ringing.
  static const double flexPulseRest = 0.25;

  /// The largest move, in points, of a menu edge that the flex's return
  /// may still make when it counts as at rest.
  ///
  /// A NEAR trade, not a measured value (0.03 px on a 3x screen,
  /// invisible): the return on the flex spec's scale spring stops driving
  /// frames below it.
  static const double flexReturnRest = 0.01;

  /// The context preview and menu's margin inside the safe area, in points.
  ///
  /// Measured on the iOS 27 simulator: a 390 point card in a 402 point
  /// window fits to 370 (context-menu passport, "Viewport fitting").
  static const double contextMargin = 16;

  /// How far, in points, a finger on a context menu's preview moves before it
  /// pulls the preview.
  ///
  /// Fitted to the iOS 27.2 simulator (context-menu passport, "The morph under
  /// the finger").
  static const double previewPullSlop = 10;

  /// The band a context menu's preview follows a finger on, along each axis.
  ///
  /// Fitted to the iOS 27.2 simulator (context-menu passport, "The morph under
  /// the finger").
  static const previewBand = RubberBand(
    0,
    0,
    dimension: 16.5,
    coefficient: 0.183,
  );

  /// The spring a context menu's preview follows a finger on.
  ///
  /// Fitted to the iOS 27.2 simulator (context-menu passport, "The morph under
  /// the finger").
  static const previewFollowSpring = Spring.response(0.25);

  /// The spring a context menu's preview goes back on once the finger lifts.
  ///
  /// Fitted to the iOS 27.2 simulator (context-menu passport, "The morph under
  /// the finger").
  static const previewReturnSpring = Spring.response(0.575, dampingRatio: 0.8);

  /// Where a finger that has dragged by [travel] pulls a context menu's
  /// preview, for a menu below it when [side] is 1 and above it when -1:
  /// across and away from the menu, never toward it.
  static Offset previewPull(Offset travel, {required double side}) => Offset(
    previewBand.overshoot(travel.dx),
    side * previewBand.overshoot(math.min(0, side * travel.dy)),
  );

  /// The spring that opens the menu: [measuredOpenSpring], unless an app's
  /// style set one ([copyWith]).
  Spring get openSpring => _open ?? measuredOpenSpring;

  /// The spring that closes the menu: [measuredCloseSpring], unless an
  /// app's style set one ([copyWith]).
  Spring get closeSpring => _close ?? measuredCloseSpring;

  /// The morph's eject spring at its speed, which the menu opens on under
  /// Reduce Motion whatever an app's style sets.
  Spring get measuredOpenSpring => morph.atSpeed(morph.eject);

  /// The morph's absorb spring at its speed, which the menu closes on under
  /// Reduce Motion whatever an app's style sets.
  Spring get measuredCloseSpring => morph.atSpeed(morph.absorb);

  /// Seconds a bar item's menu opens after an inline button's, on top of
  /// [tapOpenDelay].
  ///
  /// Measured on an iPhone 16 Pro (menu-button passport, "Bar item menu as
  /// primary action").
  static const double barItemTapLag = 0.013;

  /// The stretch UIKit's open menu takes under a finger, as the scale of
  /// its width and height and the drift of its center across and of its
  /// edge facing the button along the vertical.
  ///
  /// [translation] is the finger's travel from its touch-down,
  /// [inBounds] the travel of the finger clamped into the menu's bounds,
  /// [size] the menu's size at rest, [velocity] the pulse channel's
  /// velocity ([flexPulseSpring]) and [side] +1 for a menu below its
  /// button, -1 above it: [FlexInteraction.menuTargets] on [flex] with
  /// [flexInBoundsPoints].
  ///
  /// Measured (menu-button passport, "Spec - finger dragged on and off the open
  /// menu").
  FlexValues flexTargets({
    required Offset translation,
    required Offset inBounds,
    required Size size,
    required double velocity,
    required double side,
  }) => FlexInteraction.menuTargets(
    spec: flex,
    inBoundsPoints: flexInBoundsPoints,
    translation: translation,
    inBounds: inBounds,
    size: size,
    velocity: velocity,
    side: side,
  );

  /// The fusion envelope [t] seconds after an open, or a close when
  /// [opening] is false, before it is limited to [fusionRadius].
  ///
  /// It rises as `1 - exp(-t / rise)` and, after the hold, falls as a
  /// critically damped spring released from rest.
  double fusionEnvelope(double t, {required bool opening}) {
    if (t <= 0) return 0;
    final rise = opening ? fusionOpenRise : fusionCloseRise;
    final hold = opening ? fusionOpenHold : fusionCloseHold;
    final amplitude = opening ? fusionRadius : fusionCloseAmplitude;
    final fall = math.max<double>(t - hold, 0);
    final w = fusionSpring.omega;
    return amplitude *
        (1 - math.exp(-t / rise)) *
        (1 + w * fall) *
        math.exp(-w * fall);
  }

  /// Whether the fusion envelope started [t] seconds ago has fallen
  /// under [fusionCutoff] for good.
  bool fusionEnded(double t, {required bool opening}) =>
      t > (opening ? fusionOpenHold : fusionCloseHold) &&
      fusionEnvelope(t, opening: opening) < fusionCutoff;

  /// The glow a finger raises on the open menu ([glowDiameter]).
  TouchGlowMotion touchGlow() => TouchGlowMotionInternal.create(
    flex: flex,
    diameter: glowDiameter,
    riseLag: glowRiseLag,
    minimumLit: glowMinimumLit,
  );

  /// The measured iOS 27 menu.
  static const standard = MenuTuning();

  /// The measured iOS 27 context menu: the menu of [standard] on the
  /// morph of [MenuMorphSpec.context], dimming the page by
  /// [MenuDim.context], closing as [MenuReducedMotion.context] under
  /// Reduce Motion.
  static const context = MenuTuning(
    morph: MenuMorphSpec.context,
    contentBlur: 4,
    dim: MenuDim.context,
    reduced: MenuReducedMotion.context,
  );
}
