/// Why a read takes the screen behind its glass, as a backdrop filter does,
/// rather than a copy of what lies under it: on Impeller the frame goes
/// offscreen for it, a pass over the whole screen, every frame it shows.
enum LiquidGlassBackdropCause {
  /// Its layer is rotated, skewed or seen in perspective.
  turned,

  /// Its layer is scaled in a way its effect does not follow from a copy:
  /// more than a quarter further along one axis than along the other, or at
  /// all for an image filter that is neither a frost nor a color filter, and
  /// for an app's shader.
  scaled,

  /// It is an app's shader composited otherwise than over what lies under
  /// it.
  blendMode,

  /// A layer under it that a copy cannot draw: a platform view, a backdrop
  /// filter the composer does not plan, a layer type it does not know, or a
  /// texture under glass that fades.
  undrawableUnder,

  /// It lies over glass that reads the backdrop.
  overBackdropGlass,

  /// It reads only the pixel it draws and fades: a copy cannot carry its
  /// opacity, and an image of what lies under it would be drawn again every
  /// frame that changes, where the backdrop gives the same pixels.
  fades,

  /// Nothing of it is on the screen, and the scene is an image of a page that
  /// may show it all the same (`OffsetLayer.toImage`): a copy would hold
  /// nothing there.
  offScreen,

  /// The composer reads no copies in this build or test.
  copiesOff,
}
