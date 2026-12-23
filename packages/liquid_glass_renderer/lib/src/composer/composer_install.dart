import 'package:liquid_glass_renderer/src/composer/copy_warm_up.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:meta/meta.dart';

const _composerPlanning = GlassPlanning(
  newPlanner: GlassComposer.new,
  warmUp: warmCopies,
);

/// Has the glass of every view planned by the renderer's composer, which
/// lets glass and every `LiquidGlassBackdropFilterLayer` read copies of what
/// lies under them and share one read between glass; without it each reads
/// its own backdrop.
///
/// Nothing installs it but a call: an app calls it before `runApp`, a
/// widget library before its first glass builds. It plans every view's
/// glass from each view's next frame on and stays installed; installing it
/// again changes nothing. Called before `precacheLiquidGlass`, the warm-up
/// draws the copies' pipelines too; called after a warm-up ran, it runs the
/// warm-up again with them.
///
/// The first call decides [readsCopies]: false keeps the composer's planning
/// but has every glass read its backdrop, in every build. An app on a widget
/// library that installs the composer itself, and that wants no copies,
/// calls this first with false, before `runApp`.
void installLiquidGlassComposer({bool readsCopies = true}) {
  if (identical(GlassFrames.planning, _composerPlanning)) return;
  composerReadsCopies = readsCopies;
  GlassFrames.install(_composerPlanning);
}

/// Whether the installed composer may read copies at all
/// ([installLiquidGlassComposer]).
@internal
bool composerReadsCopies = true;

/// Whether [installLiquidGlassComposer] ran since the composer was last
/// taken out ([debugUninstallGlassComposer]).
@visibleForTesting
bool get debugGlassComposerInstalled =>
    identical(GlassFrames.planning, _composerPlanning);

/// Takes the composer out again, for a test of what glass draws without it.
/// No glass may be attached then: an app never takes it out.
@visibleForTesting
void debugUninstallGlassComposer() => GlassFrames.debugInstallDirect();
